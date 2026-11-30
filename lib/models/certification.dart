import 'package:json_annotation/json_annotation.dart';

part 'certification.g.dart';

@JsonSerializable(fieldRename: FieldRename.snake)
class Certification {
  const Certification({
    this.id,
    required this.name,
    required this.issuer,
    required this.credentialUrl,
  });

  @JsonKey(includeToJson: false)
  final int? id;
  final String name;
  final String issuer;
  final String credentialUrl;

  factory Certification.fromJson(Map<String, dynamic> json) =>
      _$CertificationFromJson(json);

  Map<String, dynamic> toJson() => _$CertificationToJson(this);
}
