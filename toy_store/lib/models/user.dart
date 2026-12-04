enum UserRole {
  owner,
  admin,
  kasir;

  static UserRole fromApi(String? value) {
    switch (value) {
      case 'owner':
        return UserRole.owner;
      case 'admin':
        return UserRole.admin;
      default:
        return UserRole.kasir;
    }
  }

  String get apiValue => name;

  String get label {
    switch (this) {
      case UserRole.owner:
        return 'Owner';
      case UserRole.admin:
        return 'Admin';
      case UserRole.kasir:
        return 'Kasir';
    }
  }

  String get description {
    switch (this) {
      case UserRole.owner:
        return 'Akses penuh: laporan, laba/rugi, dan kelola akun';
      case UserRole.admin:
        return 'Kelola produk, stok, distributor, dan pembelian';
      case UserRole.kasir:
        return 'Transaksi penjualan dan riwayat nota sendiri';
    }
  }
}

class User {
  const User({
    required this.id,
    required this.name,
    required this.email,
    required this.role,
    required this.isActive,
  });

  final int id;
  final String name;
  final String email;
  final UserRole role;
  final bool isActive;

  factory User.fromJson(Map<String, dynamic> json) => User(
        id: json['id'] as int,
        name: json['name'] as String? ?? '-',
        email: json['email'] as String? ?? '-',
        role: UserRole.fromApi(json['role'] as String?),
        isActive: json['is_active'] as bool? ?? true,
      );

  bool get isOwner => role == UserRole.owner;
  bool get isAdmin => role == UserRole.admin;
  bool get isKasir => role == UserRole.kasir;

  /// Admin dan owner boleh mengelola master data.
  bool get canManageMasterData => isOwner || isAdmin;
  /// Kasir boleh melihat stok jika owner/admin mengizinkan.
  bool get canViewStock => isOwner || isAdmin;
  /// Owner/Admin boleh mengelola pembelian.
  bool get canManagePurchases => isOwner || isAdmin;

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'email': email,
        'role': role.apiValue,
        'is_active': isActive,
      };
}
