///|
/// Convert explicit yuan or ten-thousand-yuan amounts without rounding.
fn decimal_cents(text : String) -> Result[Int64, String] {
  let (number, scale) = match text.strip_suffix("万元") {
    Some(number) => (number.trim().to_owned(), 6)
    None =>
      match text.strip_suffix("元") {
        Some(number) => (number.trim().to_owned(), 2)
        None => return Err("缺少元或万元单位")
      }
  }
  let mut fen = 0L
  let mut point = false
  let mut fractional = 0
  let mut group_digits = 0
  let mut grouped = false
  let limit = 99999999999999L
  for ch in number.iter() {
    if ch == ',' && !point {
      if group_digits == 0 || group_digits > 3 || (grouped && group_digits != 3) {
        return Err("千位分隔不正确")
      }
      grouped = true
      group_digits = 0
      continue
    }
    if ch == '.' {
      if point || group_digits == 0 || (grouped && group_digits != 3) {
        return Err("小数点或千位分隔不正确")
      }
      point = true
      continue
    }
    if ch < '0' || ch > '9' {
      return Err("含有无法确认为金额的字符")
    }
    let digit = (ch.to_int() - '0'.to_int()).to_int64()
    if point {
      fractional += 1
      if fractional > scale {
        if digit != 0L {
          return Err("金额精度小于一分")
        }
        continue
      }
    } else {
      group_digits += 1
    }
    if fen > (limit - digit) / 10L {
      return Err("金额超出支持范围")
    }
    fen = fen * 10L + digit
  }
  if group_digits == 0 ||
    (grouped && group_digits != 3) ||
    (point && fractional == 0) {
    return Err("数字或千位分隔不完整")
  }
  for i = fractional; i < scale; i = i + 1 {
    if fen > limit / 10L {
      return Err("金额超出支持范围")
    }
    fen *= 10L
  }
  Ok(fen)
}
