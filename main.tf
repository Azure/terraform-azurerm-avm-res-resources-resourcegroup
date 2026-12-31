module "interfaces" {
  source  = "Azure/avm-utl-interfaces/azure"
  version = "0.10.0"

  enable_telemetry                 = var.enable_telemetry
  location                         = var.location
  lock                             = var.lock
  role_assignment_definition_scope = var.parent_id
  role_assignments                 = var.role_assignments
}

resource "azapi_resource" "this" {
  count = var.ignore_tag_changes ? 0 : 1

  location  = var.location
  name      = var.name
  parent_id = var.parent_id
  type      = var.resource_types.resources_resource_groups
  body = {
    properties = {}
    managedBy  = var.managed_by
  }
  ignore_body_changes = length(var.ignore_body_changes.resources_resource_groups) > 0 ? var.ignore_body_changes.resources_resource_groups : null
  response_export_values = [
    "id",
    "name",
    "location",
  ]
  retry = var.retry
  tags  = var.tags

  dynamic "timeouts" {
    for_each = var.timeouts == null ? [] : [var.timeouts]
    content {
      create = timeouts.value.create
      delete = timeouts.value.delete
      read   = timeouts.value.read
      update = timeouts.value.update
    }
  }
}

resource "azapi_resource" "this_ignore_tag_changes" {
  count = var.ignore_tag_changes ? 1 : 0

  location  = var.location
  name      = var.name
  parent_id = var.parent_id
  type      = var.resource_types.resources_resource_groups
  body = {
    properties = {}
    managedBy  = var.managed_by
  }
  ignore_body_changes = length(var.ignore_body_changes.resources_resource_groups) > 0 ? var.ignore_body_changes.resources_resource_groups : null
  response_export_values = [
    "id",
    "name",
    "location",
  ]
  retry = var.retry
  tags  = var.tags

  dynamic "timeouts" {
    for_each = var.timeouts == null ? [] : [var.timeouts]
    content {
      create = timeouts.value.create
      delete = timeouts.value.delete
      read   = timeouts.value.read
      update = timeouts.value.update
    }
  }

  lifecycle {
    ignore_changes = [tags]
  }
}

locals {
  resource_group = one(concat(azapi_resource.this[*], azapi_resource.this_ignore_tag_changes[*]))
}

resource "azapi_resource" "lock" {
  count = var.lock != null ? 1 : 0

  name                   = coalesce(module.interfaces.lock_azapi.name, "lock-${var.lock.kind}")
  parent_id              = local.resource_group.id
  type                   = var.resource_types.authorization_locks
  body                   = module.interfaces.lock_azapi.body
  ignore_body_changes    = length(var.ignore_body_changes.authorization_locks) > 0 ? var.ignore_body_changes.authorization_locks : null
  response_export_values = []
  retry                  = var.retry

  dynamic "timeouts" {
    for_each = var.timeouts == null ? [] : [var.timeouts]
    content {
      create = timeouts.value.create
      delete = timeouts.value.delete
      read   = timeouts.value.read
      update = timeouts.value.update
    }
  }
}

resource "azapi_resource" "role_assignments" {
  for_each = module.interfaces.role_assignments_azapi

  name                   = each.value.name
  parent_id              = local.resource_group.id
  type                   = var.resource_types.authorization_role_assignments
  body                   = each.value.body
  ignore_body_changes    = length(var.ignore_body_changes.authorization_role_assignments) > 0 ? var.ignore_body_changes.authorization_role_assignments : null
  response_export_values = []
  retry                  = var.retry

  dynamic "timeouts" {
    for_each = var.timeouts == null ? [] : [var.timeouts]
    content {
      create = timeouts.value.create
      delete = timeouts.value.delete
      read   = timeouts.value.read
      update = timeouts.value.update
    }
  }
}

moved {
  from = azurerm_resource_group.this
  to   = azapi_resource.this
}

moved {
  from = azapi_resource.this
  to   = azapi_resource.this[0]
}

moved {
  from = azurerm_management_lock.this[0]
  to   = azapi_resource.lock[0]
}

moved {
  from = azurerm_role_assignment.this
  to   = azapi_resource.role_assignments
}
