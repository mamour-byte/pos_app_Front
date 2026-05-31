/// Classe utilitaire pour représenter un résultat qui peut être soit un succès (Right) soit un échec (Left)
/// Pattern Either pour la gestion d'erreur fonctionnelle
class Either<L, R> {
  final L? _left;
  final R? _right;

  const Either._(this._left, this._right);

  /// Crée un Either avec une valeur Left (échec)
  factory Either.left(L value) => Either._(value, null);

  /// Crée un Either avec une valeur Right (succès)
  factory Either.right(R value) => Either._(null, value);

  /// Vérifie si c'est un Left
  bool get isLeft => _left != null;

  /// Vérifie si c'est un Right
  bool get isRight => _right != null;

  /// Retourne la valeur Left ou null
  L? get left => _left;

  /// Retourne la valeur Right ou null
  R? get right => _right;

  /// Transforme la valeur Right si c'est un Right
  Either<L, R2> map<R2>(R2 Function(R) fn) {
    if (isRight) {
      return Either.right(fn(_right!));
    }
    return Either.left(_left!);
  }

  /// Transforme la valeur Left si c'est un Left
  Either<L2, R> mapLeft<L2>(L2 Function(L) fn) {
    if (isLeft) {
      return Either.left(fn(_left!));
    }
    return Either.right(_right!);
  }

  /// Exécute une fonction selon le cas
  T fold<T>(T Function(L) ifLeft, T Function(R) ifRight) {
    if (isLeft) {
      return ifLeft(_left!);
    }
    return ifRight(_right!);
  }

  @override
  String toString() => isLeft ? 'Left($_left)' : 'Right($_right)';

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is Either<L, R> &&
      other._left == _left &&
      other._right == _right;
  }

  @override
  int get hashCode => _left.hashCode ^ _right.hashCode;
}
