# EvacuNet - Decentralized Emergency Evacuation Registry

## Overview

EvacuNet is a decentralized emergency evacuation registry built on the Stacks blockchain using Clarity smart contracts. It provides a verified network of safe zones, emergency coordination, and real-time evacuation management during crisis situations. The system ensures transparency, reliability, and accessibility when lives are at stake.

## System Architecture

The EvacuNet system consists of two main smart contracts:

### 1. Safe Zones Contract (`safe-zones.clar`)
- Manages registration and verification of safe zone locations
- Tracks safe zone capacity, resources, and status
- Handles verification by authorized emergency authorities
- Maintains safe zone ratings and accessibility information
- Records real-time occupancy and availability

### 2. Emergency Coordinator Contract (`emergency-coordinator.clar`)
- Manages emergency events and evacuation procedures
- Coordinates evacuation assignments and routing
- Tracks evacuee registrations and safe zone assignments
- Handles emergency alerts and status updates
- Maintains emergency contact information and communication logs

## Core Features

### Safe Zone Management
- **Registration**: Property owners and authorities can register safe zones
- **Verification**: Multi-level verification by emergency authorities
- **Capacity Tracking**: Real-time monitoring of safe zone capacity and availability
- **Resource Management**: Track available resources (medical, food, shelter)
- **Accessibility**: Document accessibility features for disabled individuals
- **Rating System**: Community and authority-based rating system

### Emergency Coordination
- **Event Declaration**: Authorized personnel can declare emergency events
- **Evacuation Planning**: Automated assignment of evacuees to optimal safe zones
- **Real-time Updates**: Status updates on evacuations and safe zone conditions
- **Communication Hub**: Emergency messaging and alert system
- **Route Optimization**: Suggest optimal evacuation routes based on capacity
- **Resource Allocation**: Coordinate resource distribution across safe zones

### Verification & Trust
- **Authority Verification**: Multi-signature verification by emergency authorities
- **Community Validation**: Community-based verification for local safe zones
- **Reputation System**: Track reliability and effectiveness of safe zones
- **Audit Trail**: Immutable record of all emergency actions and decisions

## Smart Contract Functions

### Safe Zones Contract
- `register-safe-zone`: Register a new safe zone location
- `verify-safe-zone`: Authority verification of safe zones
- `update-safe-zone-status`: Update capacity and availability
- `rate-safe-zone`: Community rating system
- `get-safe-zone-info`: Retrieve safe zone details
- `find-available-zones`: Search for available safe zones by location

### Emergency Coordinator Contract
- `declare-emergency`: Declare an emergency event in a geographic area
- `register-evacuee`: Register individuals needing evacuation
- `assign-safe-zone`: Assign evacuees to appropriate safe zones
- `update-evacuation-status`: Track evacuation progress
- `send-emergency-alert`: Broadcast emergency alerts
- `resolve-emergency`: Mark emergency as resolved

## Safe Zone Categories

1. **Public Buildings**: Schools, community centers, government buildings
2. **Medical Facilities**: Hospitals, clinics with enhanced medical resources
3. **Private Residences**: Verified private homes offering temporary shelter
4. **Commercial Spaces**: Hotels, large retail spaces, warehouses
5. **Outdoor Areas**: Parks, stadiums, open areas for large gatherings

## Verification Levels

- **Level 1**: Self-registered, pending verification
- **Level 2**: Community verified by local residents
- **Level 3**: Authority verified by emergency services
- **Level 4**: Government certified emergency shelter
- **Level 5**: Military-grade secure facility

## Emergency Types Supported

- Natural disasters (earthquakes, floods, hurricanes, wildfires)
- Industrial accidents (chemical spills, explosions, radiation)
- Security threats (terrorism, civil unrest, active shooters)
- Public health emergencies (pandemic outbreaks, contamination)
- Infrastructure failures (power grid, water system, transportation)

## Geographic Coverage

The system uses a coordinate-based geographic system to:
- Define safe zone locations with precise coordinates
- Create emergency zones and evacuation perimeters
- Calculate optimal evacuation routes and distances
- Manage regional emergency authority jurisdictions

## Data Privacy & Security

- **Anonymized Evacuee Data**: Personal information encrypted and anonymized
- **Secure Communications**: End-to-end encrypted emergency messaging
- **Access Controls**: Role-based access to sensitive information
- **Data Retention**: Automatic data purging after emergency resolution
- **Audit Compliance**: Full transparency for post-emergency analysis

## Getting Started

### Prerequisites
- Clarinet CLI installed
- Stacks wallet for testing
- Basic understanding of Clarity smart contracts

### Installation
1. Clone this repository
2. Run `clarinet check` to validate contracts
3. Use `clarinet console` for local testing
4. Deploy to testnet when ready

### Testing
```bash
# Check contract syntax
clarinet check

# Run test suite
clarinet test

# Start local development environment
clarinet integrate
```

## Usage Examples

### Registering a Safe Zone
```clarity
;; Register a community center as a safe zone
(contract-call? .safe-zones register-safe-zone 
  "Downtown Community Center"
  "123 Main St, City, State"
  u100  ;; capacity
  u40   ;; latitude (scaled)
  u74   ;; longitude (scaled)
  "public-building"
  "Full ADA accessibility, generator backup")
```

### Declaring an Emergency
```clarity
;; Emergency coordinator declares a wildfire emergency
(contract-call? .emergency-coordinator declare-emergency
  "Wildfire Emergency - Sector 7"
  "wildfire"
  u40  ;; center latitude
  u74  ;; center longitude
  u5   ;; radius (miles)
  u3)  ;; severity level
```

## Emergency Response Workflow

1. **Emergency Declaration**: Authorized personnel declare emergency
2. **Safe Zone Activation**: Available safe zones are identified and activated
3. **Evacuee Registration**: Individuals register for evacuation assistance
4. **Assignment Algorithm**: Smart routing to optimize safe zone assignments
5. **Real-time Updates**: Continuous status updates and communication
6. **Resource Coordination**: Distribution of supplies and medical assistance
7. **Resolution**: Emergency marked as resolved, data archived

## Token Economics

- **Verification Rewards**: Emergency authorities earn tokens for timely verifications
- **Safe Zone Incentives**: Property owners receive tokens for maintaining safe zones
- **Community Participation**: Residents earn tokens for accurate community ratings
- **Emergency Response**: First responders receive bonus tokens during active emergencies

## Governance

- **Emergency Authority Council**: Certified emergency management officials
- **Community Representatives**: Elected local community leaders
- **Technical Committee**: Blockchain and emergency management experts
- **Voting Mechanism**: Weighted voting based on role and reputation

## Integration Capabilities

- **Emergency Services**: Integration with 911 systems and first responders
- **Weather Services**: Real-time weather and disaster data feeds
- **Transportation**: Public transit and ride-sharing coordination
- **Medical Systems**: Hospital capacity and ambulance dispatch
- **Government Systems**: FEMA, local emergency management agencies

## Roadmap

- [ ] Mobile app for real-time emergency updates
- [ ] AI-powered evacuation route optimization
- [ ] Integration with IoT sensors for real-time monitoring
- [ ] Multi-language support for diverse communities
- [ ] Satellite communication backup systems
- [ ] International emergency coordination protocols

## Contributing

This project aims to save lives during emergencies. Contributions from emergency management professionals, blockchain developers, and community organizers are welcome.

## License

MIT License - This project is open source to maximize adoption and save lives.

## Emergency Contact

For critical emergencies, always contact local emergency services (911 in the US). This system is designed to supplement, not replace, existing emergency response systems.

## Support

For technical support and feature requests, please open an issue in the project repository. For emergency management partnership inquiries, contact the development team directly.