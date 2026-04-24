class AppUserModel {
  const AppUserModel({
    required this.name,
    required this.profession,
    this.avatarPath,
  });

  final String name;
  final String profession;
  final String? avatarPath;

  Map<String, dynamic> toJson() {
    return <String, dynamic>{
      'name': name,
      'profession': profession,
      'avatarPath': avatarPath,
    };
  }

  factory AppUserModel.fromJson(Map<dynamic, dynamic> json) {
    return AppUserModel(
      name: (json['name'] ?? '') as String,
      profession: (json['profession'] ?? '') as String,
      avatarPath: json['avatarPath'] as String?,
    );
  }
}
