/// Example Admin Locations and Coverage Zones
class AdminLocation {
  final String adminId;
  final String adminName;
  final String email;
  final String phone;
  final List<String> assignedZones;
  final List<LocationZone> locations;

  const AdminLocation({
    required this.adminId,
    required this.adminName,
    required this.email,
    required this.phone,
    required this.assignedZones,
    required this.locations,
  });
}

class LocationZone {
  final String zoneName;
  final String area;
  final double latitude;
  final double longitude;
  final int potholesDetected;
  final int potholesResolved;

  const LocationZone({
    required this.zoneName,
    required this.area,
    required this.latitude,
    required this.longitude,
    required this.potholesDetected,
    required this.potholesResolved,
  });
}

/// Example Admin Data
final List<AdminLocation> exampleAdmins = [
  AdminLocation(
    adminId: 'demo_admin_1',
    adminName: 'John Kumar',
    email: 'john.kumar@road-guard.in',
    phone: '+91 9876543210',
    assignedZones: [
      'Downtown Hyderabad',
      'Commercial District',
      'Highway Corridor'
    ],
    locations: [
      LocationZone(
        zoneName: 'Downtown Hyderabad',
        area: 'Secunderabad Circle - Abids Road',
        latitude: 17.3850,
        longitude: 78.4867,
        potholesDetected: 12,
        potholesResolved: 8,
      ),
      LocationZone(
        zoneName: 'Commercial District',
        area: 'Begumpet - Ameerpet',
        latitude: 17.3880,
        longitude: 78.4890,
        potholesDetected: 8,
        potholesResolved: 5,
      ),
      LocationZone(
        zoneName: 'Highway Corridor',
        area: 'JNTU Road - Outer Ring Road',
        latitude: 17.3875,
        longitude: 78.4920,
        potholesDetected: 5,
        potholesResolved: 2,
      ),
    ],
  ),
  AdminLocation(
    adminId: 'demo_admin_2',
    adminName: 'Sarah Patel',
    email: 'sarah.patel@road-guard.in',
    phone: '+91 9876543211',
    assignedZones: ['Suburb North', 'Residential Area', 'Shopping Complex'],
    locations: [
      LocationZone(
        zoneName: 'Suburb North',
        area: 'Banjara Hills - Jubilee Hills',
        latitude: 17.3865,
        longitude: 78.4850,
        potholesDetected: 10,
        potholesResolved: 7,
      ),
      LocationZone(
        zoneName: 'Residential Area',
        area: 'Mehdipatnam - Masab Tank',
        latitude: 17.3920,
        longitude: 78.4900,
        potholesDetected: 6,
        potholesResolved: 4,
      ),
      LocationZone(
        zoneName: 'Shopping Complex',
        area: 'Himayat Nagar - Nampally',
        latitude: 17.3895,
        longitude: 78.4865,
        potholesDetected: 3,
        potholesResolved: 1,
      ),
    ],
  ),
  AdminLocation(
    adminId: 'demo_admin_3',
    adminName: 'Mike Singh',
    email: 'mike.singh@road-guard.in',
    phone: '+91 9876543212',
    assignedZones: ['Suburb South', 'Industrial Area', 'Outer Ring'],
    locations: [
      LocationZone(
        zoneName: 'Suburb South',
        area: 'Raidurg - Madhapur',
        latitude: 17.3810,
        longitude: 78.4830,
        potholesDetected: 14,
        potholesResolved: 9,
      ),
      LocationZone(
        zoneName: 'Industrial Area',
        area: 'HITEC City - Gachibowli',
        latitude: 17.3830,
        longitude: 78.4880,
        potholesDetected: 7,
        potholesResolved: 6,
      ),
      LocationZone(
        zoneName: 'Outer Ring',
        area: 'KPHB - Kukatpalli',
        latitude: 17.3805,
        longitude: 78.4815,
        potholesDetected: 4,
        potholesResolved: 2,
      ),
    ],
  ),
];
