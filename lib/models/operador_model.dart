/// Colaborador da bancada de QA.
class OperadorModel {
  const OperadorModel({
    required this.id,
    required this.nome,
  });

  final String id;
  final String nome;

  factory OperadorModel.fromMap(Map<String, dynamic> map) {
    return OperadorModel(
      id: map['id'] as String? ?? '',
      nome: map['nome'] as String? ?? '',
    );
  }

  Map<String, dynamic> toMap() => {
        'id': id,
        'nome': nome,
      };

  @override
  String toString() => nome;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is OperadorModel && id == other.id && nome == other.nome;

  @override
  int get hashCode => Object.hash(id, nome);
}
