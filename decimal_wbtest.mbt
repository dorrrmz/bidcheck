///|
test "元与万元按整数分比较" {
  assert_true(decimal_cents("12.08 万元") == Ok(12080000L))
  assert_true(decimal_cents("12.08 元") == Ok(1208L))
  assert_true(decimal_cents("1.000001万元") == Ok(1000001L))
  assert_true(decimal_cents("12.3400元") == Ok(1234L))
  assert_true(decimal_cents("999,999,999,999.99元") == Ok(99999999999999L))
}

///|
test "不舍入、猜测或忽略错误分组" {
  for
    raw in [
      "12", "1,23元", "1,000,5元", ",001元", "1.元", "0.009元", "0.0000001万元",
      "1 2元", "1000000000000元", "-5元", "1e4元",
    ] {
    guard decimal_cents(raw) is Err(_) else { fail(raw) }
  }
}
