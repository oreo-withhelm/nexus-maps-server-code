Nexus.Maps.IsTesting = false
Nexus.Maps.TestingSocket = "ws://localhost:3100"
Nexus.Maps.ProductionSocket = "wss://www.nexusmaps.xyz/socket"

Nexus.Maps.Domain = Nexus.Maps.IsTesting and "http://localhost:3000" or "https://www.nexusmaps.xyz"