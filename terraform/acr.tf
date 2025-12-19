resource "azurerm_container_registry" "project_pnt_acr" {
    name = "2702271852versatilacr"
    resource_group_name = azurerm_resource_group.project-pnt-rg.name
    location            = azurerm_resource_group.project-pnt-rg.location
    sku                 = "Basic"
    admin_enabled       = false
}
