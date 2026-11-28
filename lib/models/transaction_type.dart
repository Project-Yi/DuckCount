/// 账单与分类的收支类型枚举。
enum TransactionType {
  expense('expense', '支出', '-'),
  income('income', '收入', '+');

  const TransactionType(this.dbValue, this.label, this.signPrefix);

  final String dbValue;
  final String label;
  final String signPrefix;

  static TransactionType fromDb(String value) {
    return values.firstWhere(
      (e) => e.dbValue == value,
      orElse: () => TransactionType.expense,
    );
  }
}
