variables {
  location  = "eastus"
  name      = "rg-test"
  parent_id = "/subscriptions/00000000-0000-0000-0000-000000000000"
  lock = {
    kind = "CanNotDelete"
  }
}

mock_provider "azapi" {
  mock_data "azapi_client_config" {
    defaults = {
      subscription_id          = "00000000-0000-0000-0000-000000000000"
      subscription_resource_id = "/subscriptions/00000000-0000-0000-0000-000000000000"
      tenant_id                = "00000000-0000-0000-0000-000000000000"
    }
  }

  mock_data "azapi_resource_list" {
    defaults = {
      output = {
        results = [
          {
            id        = "/subscriptions/00000000-0000-0000-0000-000000000000/providers/Microsoft.Authorization/roleDefinitions/acdd72a7-3385-48ef-bd42-f606fba81ae7"
            role_name = "Reader"
          },
          {
            id        = "/providers/Microsoft.Authorization/roleDefinitions/2a2b9908-6ea1-4ae2-8e65-a410df84e7d1"
            role_name = "/providers/Microsoft.Authorization/roleDefinitions/2a2b9908-6ea1-4ae2-8e65-a410df84e7d1"
          },
        ]
      }
    }
  }
}

mock_provider "random" {}

run "test_valid_resource_group_name" {
  command = plan

  providers = {
    azapi = azapi

    random = random
  }

  assert {
    condition     = azapi_resource.this[0].parent_id == var.parent_id
    error_message = "Expected the resource group to use the supplied parent_id"
  }

  assert {
    condition     = azapi_resource.telemetry[0].parent_id == data.azapi_client_config.telemetry[0].subscription_resource_id
    error_message = "Expected telemetry to use the active subscription scope"
  }

  variables {
    name      = "rg-niceresourcegroup-name"
    parent_id = "/subscriptions/11111111-1111-1111-1111-111111111111"
  }
}

run "test_invalid_parent_id" {
  command = plan

  providers = {
    azapi = azapi

    random = random
  }

  variables {
    parent_id = "not-a-subscription-resource-id"
  }

  expect_failures = [
    var.parent_id
  ]
}

run "test_resource_control_overrides" {
  command = plan

  providers = {
    azapi  = azapi
    random = random
  }

  variables {
    timeouts = null
    lock = {
      kind  = "CanNotDelete"
      notes = "Managed by Terraform"
    }
    role_assignments = {
      reader = {
        role_definition_id_or_name = "Reader"
        principal_id               = "a1542709-380b-49dd-bcde-a74351bc22cb"
      }
    }
    resource_types = {
      authorization_locks            = "Microsoft.Authorization/locks@2016-09-01"
      authorization_role_assignments = "Microsoft.Authorization/roleAssignments@2020-04-01-preview"
      resources_resource_groups      = "Microsoft.Resources/resourceGroups@2021-04-01"
    }
    ignore_body_changes = {
      authorization_locks            = ["properties.notes"]
      authorization_role_assignments = ["properties.description"]
      resources_resource_groups      = ["managedBy"]
    }
  }

  assert {
    condition     = azapi_resource.this[0].type == var.resource_types.resources_resource_groups && azapi_resource.lock[0].type == var.resource_types.authorization_locks && azapi_resource.role_assignments["reader"].type == var.resource_types.authorization_role_assignments
    error_message = "Expected each resource to use its resource type override"
  }

  assert {
    condition     = azapi_resource.lock[0].body.properties.notes == "Managed by Terraform"
    error_message = "Expected lock notes to be included in the lock body"
  }
}

run "test_ignored_tag_resource_type_override" {
  command = plan

  providers = {
    azapi  = azapi
    random = random
  }

  variables {
    ignore_tag_changes = true
    resource_types = {
      resources_resource_groups = "Microsoft.Resources/resourceGroups@2021-04-01"
    }
    ignore_body_changes = {
      resources_resource_groups = ["managedBy"]
    }
  }

  assert {
    condition     = azapi_resource.this_ignore_tag_changes[0].type == var.resource_types.resources_resource_groups
    error_message = "Expected the ignore-tag-changes resource to use its resource type override"
  }
}

run "test_custom_timeouts" {
  command = plan

  providers = {
    azapi  = azapi
    random = random
  }

  variables {
    timeouts = {
      create = "20m"
      delete = "30m"
    }
    role_assignments = {
      reader = {
        role_definition_id_or_name = "Reader"
        principal_id               = "a1542709-380b-49dd-bcde-a74351bc22cb"
      }
    }
  }

  assert {
    condition     = azapi_resource.this[0].timeouts.create == "20m" && azapi_resource.lock[0].timeouts.delete == "30m" && azapi_resource.role_assignments["reader"].timeouts.create == "20m"
    error_message = "Expected custom timeouts on the resource group, lock, and role assignment"
  }
}

run "test_invalid_resource_group_name_end_with_period" {
  command = plan

  providers = {
    azapi = azapi

    random = random
  }

  variables {
    name = "badresourcegroupname."
  }

  expect_failures = [
    var.name
  ]
}

run "test_invalid_resource_group_name_greater_then_90_characters" {
  command = plan

  providers = {
    azapi = azapi

    random = random
  }

  variables {
    name = "rgasdflkjsakj93jkdie9042ikojdioe03iorergasdflkjsakj93jkdie9042ikojdioe03iorergasdflkjsakj93jkdie9042ikojdioe03iore"
  }
  expect_failures = [
    var.name
  ]
}

run "test_invalid_resource_group_name_empty" {
  command = plan

  providers = {
    azapi = azapi

    random = random
  }

  variables {
    name = ""
  }
  expect_failures = [
    var.name
  ]
}

run "test_invalid_resource_group_name_null" {
  command = plan

  providers = {
    azapi = azapi

    random = random
  }

  variables {
    name = null
  }
  expect_failures = [
    var.name
  ]
}

run "test_lock_name_not_provided_value" {
  command = plan

  providers = {
    azapi = azapi

    random = random
  }

  assert {
    condition     = azapi_resource.lock[0].name == "lock-CanNotDelete"
    error_message = "Lock name didn't match expected default value"
  }
}

run "test_lock_name_provided_value" {
  command = plan

  providers = {
    azapi = azapi

    random = random
  }

  variables {
    lock = {
      kind = "CanNotDelete"
      name = "myCustomLockName"
    }
  }

  assert {
    condition     = azapi_resource.lock[0].name == var.lock.name
    error_message = "Lock name didn't match expected modified value"
  }
}

run "test_lock_kind_matches_allowed_values" {
  command = plan

  providers = {
    azapi = azapi

    random = random
  }

  assert {
    condition     = contains(["CanNotDelete", "ReadOnly", "None"], var.lock.kind)
    error_message = "Lock kind didn't match expected value"
  }
}

run "test_lock_kind_validation_succeeds" {
  command = plan

  providers = {
    azapi = azapi

    random = random
  }

  variables {
    lock = {
      kind = "badvalue"
    }
  }

  expect_failures = [
    var.lock.kind
  ]
}

run "test_role_assignment_role_definition_name" {
  command = plan

  providers = {
    azapi = azapi

    random = random
  }

  variables {
    role_assignments = {
      "role_assignment_name_test" = {
        role_definition_id_or_name = "Reader"
        principal_id               = "a1542709-380b-49dd-bcde-a74351bc22cb"
      }
    }
  }

  assert {
    condition     = azapi_resource.role_assignments["role_assignment_name_test"].body.properties.roleDefinitionId == "${var.parent_id}/providers/Microsoft.Authorization/roleDefinitions/acdd72a7-3385-48ef-bd42-f606fba81ae7"
    error_message = "Expected the role definition lookup to resolve at the supplied parent scope"
  }
}

run "test_role_assignment_role_definition_id" {
  command = plan

  providers = {
    azapi = azapi

    random = random
  }

  variables {
    role_assignments = {
      "role_assignment_id_test" = {
        role_definition_id_or_name = "/providers/Microsoft.Authorization/roleDefinitions/2a2b9908-6ea1-4ae2-8e65-a410df84e7d1"
        principal_id               = "a1542709-380b-49dd-bcde-a74351bc22cb"
      }
    }
  }
}

run "test_role_assignment_role_definition_id_validation_succeeds" {
  command = plan

  providers = {
    azapi = azapi

    random = random
  }

  variables {
    role_assignments = {
      "role_assignment_id_test" = {
        role_definition_id_or_name = "2a2b9908-6ea1-4ae2-8e65-a410df84e7d1"
        principal_id               = "a1542709-380b-49dd-bcde-a74351bc22cb"
      }
    }
  }

  expect_failures = [
    var.role_assignments
  ]
}

run "test_ignore_tag_changes_enabled" {
  command = plan

  providers = {
    azapi = azapi

    random = random
  }

  variables {
    ignore_tag_changes = true
    tags = {
      Environment = "Test"
    }
  }

  assert {
    condition     = length(azapi_resource.this) == 0
    error_message = "Expected default resource to be disabled when ignore_tag_changes is true"
  }

  assert {
    condition     = length(azapi_resource.this_ignore_tag_changes) == 1
    error_message = "Expected ignore-tag-changes resource to be enabled when ignore_tag_changes is true"
  }

  assert {
    condition     = azapi_resource.this_ignore_tag_changes[0].parent_id == var.parent_id
    error_message = "Expected the resource group to use the supplied parent_id"
  }
}
