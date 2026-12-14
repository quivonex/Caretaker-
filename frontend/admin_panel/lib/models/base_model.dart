/// Every backend record has a numeric primary key.
abstract class BaseModel {
  const BaseModel(this.id);

  final int id;
}
