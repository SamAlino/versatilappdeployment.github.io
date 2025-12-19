resource "azurerm_resource_group" "project-pnt-rg" {
  name     = "project-pnt-rg"
  location = "East Asia"
}

resource "azurerm_kubernetes_cluster" "project-pnt-aks" {
  name                = "project-pnt-aks"
  location            = azurerm_resource_group.project-pnt-rg.location
  resource_group_name = azurerm_resource_group.project-pnt-rg.name
  dns_prefix          = "exampleaks1"

  default_node_pool {
    name       = "default"
    node_count = 1
    vm_size    = "Standard_b2as_v2"
  }

  identity {
    type = "SystemAssigned"
  }

  tags = {
    Environment = "Production"
  }
}

resource "azurerm_role_assignment" "aks_acrpull" {
    scope = azurerm_container_registry.project_pnt_acr.id
    role_definition_name = "AcrPull"
    principal_id = azurerm_kubernetes_cluster.project-pnt-aks.kubelet_identity[0].object_id

    depends_on = [
    azurerm_kubernetes_cluster.project-pnt-aks,
    azurerm_container_registry.project_pnt_acr
  ]
}

resource "azurerm_virtual_network" "project-pnt-vn" {
  name                = "project-pnt-vn"
  address_space       = ["10.0.0.0/16"]
  location            = azurerm_resource_group.project-pnt-rg.location
  resource_group_name = azurerm_resource_group.project-pnt-rg.name
}

resource "azurerm_subnet" "project-pnt-subnet" {
  name                 = "project-pnt-subnet"
  resource_group_name  = azurerm_resource_group.project-pnt-rg.name
  virtual_network_name = azurerm_virtual_network.project-pnt-vn.name
  address_prefixes     = ["10.0.1.0/24"]
}

resource "azurerm_public_ip" "project-pnt-pip" {
  name                = "project-pnt-pip"
  resource_group_name = azurerm_resource_group.project-pnt-rg.name
  location            = azurerm_resource_group.project-pnt-rg.location
  allocation_method   = "Static"
}

resource "azurerm_network_interface" "project-pnt-nic" {
  name                = "project-pnt-nic"
  location            = azurerm_resource_group.project-pnt-rg.location
  resource_group_name = azurerm_resource_group.project-pnt-rg.name

  ip_configuration {
    name                          = "internal"
    subnet_id                     = azurerm_subnet.project-pnt-subnet.id
    private_ip_address_allocation = "Dynamic"
    public_ip_address_id = azurerm_public_ip.project-pnt-pip.id
  }
}

resource "azurerm_network_security_group" "project-pnt-nsg" {
  name                = "project-pnt-nsg"
  location            = azurerm_resource_group.project-pnt-rg.location
  resource_group_name = azurerm_resource_group.project-pnt-rg.name
}

resource "azurerm_network_security_rule" "allow_http" {
  name                        = "allow_http"
  priority                    = 100
  direction                   = "Inbound"
  access                      = "Allow"
  protocol                    = "Tcp"
  source_port_range           = "*"
  destination_port_range      = "80"
  source_address_prefix       = "*"
  destination_address_prefix  = "*"
  resource_group_name         = azurerm_resource_group.project-pnt-rg.name
  network_security_group_name = azurerm_network_security_group.project-pnt-nsg.name
}

resource "azurerm_network_security_rule" "allow_https" {
  name                        = "allow_https"
  priority                    = 110
  direction                   = "Inbound"
  access                      = "Allow"
  protocol                    = "Tcp"
  source_port_range           = "*"
  destination_port_range      = "443"
  source_address_prefix       = "*"
  destination_address_prefix  = "*"
  resource_group_name         = azurerm_resource_group.project-pnt-rg.name
  network_security_group_name = azurerm_network_security_group.project-pnt-nsg.name
}

resource "azurerm_network_security_rule" "allow_internal" {
  name                        = "allow-internal"
  priority                    = 120
  direction                   = "Inbound"
  access                      = "Allow"
  protocol                    = "*"
  source_port_range           = "*"
  destination_port_range      = "*"
  source_address_prefix       = "VirtualNetwork"
  destination_address_prefix  = "VirtualNetwork"
  resource_group_name         = azurerm_resource_group.project-pnt-rg.name
  network_security_group_name = azurerm_network_security_group.project-pnt-nsg.name
}

resource "azurerm_network_interface_security_group_association" "project-pnt-assoc" {
  network_interface_id      = azurerm_network_interface.project-pnt-nic.id
  network_security_group_id = azurerm_network_security_group.project-pnt-nsg.id
}


