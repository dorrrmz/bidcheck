///|
fn upper_digit(c : Char) -> Int32 {
  match c {
    '壹' => 1
    '贰' => 2
    '叁' => 3
    '肆' => 4
    '伍' => 5
    '陆' => 6
    '柒' => 7
    '捌' => 8
    '玖' => 9
    _ => 0
  }
}

///|
/// A section contains 1..9999. A skipped interior place needs exactly one 零.
fn upper_section(chars : ArrayView[Char]) -> Int32? {
  let mut pos = 0
  let mut value = 0
  let mut last_place = 0
  while pos < chars.length() {
    let zero = chars[pos] == '零'
    if zero {
      pos += 1
    }
    if pos == chars.length() {
      return None
    }
    let digit = upper_digit(chars[pos])
    if digit == 0 {
      return None
    }
    pos += 1
    let place = if pos == chars.length() {
      1
    } else {
      match chars[pos] {
        '仟' => 1000
        '佰' => 100
        '拾' => 10
        _ => return None
      }
    }
    if last_place == 0 {
      if zero {
        return None
      }
    } else if place >= last_place || zero != (place * 10 < last_place) {
      return None
    }
    if place > 1 {
      pos += 1
    }
    value += digit * place
    last_place = place
  }
  if value > 0 {
    Some(value)
  } else {
    None
  }
}

///|
fn upper_fraction(chars : ArrayView[Char], yuan : Int64) -> Int32? {
  let leading_zero = chars.length() > 0 && chars[0] == '零'
  let tail = if leading_zero { chars[1:] } else { chars }
  let may_have_jiao = !leading_zero || (yuan > 0L && yuan % 10L == 0L)
  match tail {
    ['整'] | ['正'] if !leading_zero => Some(0)
    [f, '分'] if leading_zero || yuan == 0L => {
      let f = upper_digit(f)
      if f == 0 {
        None
      } else {
        Some(f)
      }
    }
    [j, '角'] | [j, '角', '整'] | [j, '角', '正'] if may_have_jiao => {
      let j = upper_digit(j)
      if j == 0 {
        None
      } else {
        Some(j * 10)
      }
    }
    [j, '角', f, '分'] if may_have_jiao => {
      let j = upper_digit(j)
      let f = upper_digit(f)
      if j == 0 || f == 0 {
        None
      } else {
        Some(j * 10 + f)
      }
    }
    _ => None
  }
}

///|
/// Parse simplified financial numerals; the caller handles currency prefixes.
fn uppercase_cents(text : String) -> Result[Int64, String] {
  // Even the longest supported amount fits in 40 Chinese characters.
  if text.length() > 40 {
    return Err("大写金额过长")
  }
  let chars = text.to_array()
  let mut yuan = 0L
  let mut start = 0
  let mut previous_scale = 0
  let mut previous_section = 0
  for i, c in chars {
    let scale = match c {
      '亿' => 100000000
      '万' => 10000
      '元' | '圆' => 1
      _ => continue
    }
    if previous_scale > 0 && scale >= previous_scale {
      return Err("亿、万单位顺序不正确")
    }
    if i == start {
      if scale != 1 || previous_scale == 0 {
        return Err("大写单位前缺少金额")
      }
    } else if !(start == 0 && i == 1 && scale == 1 && chars[0] == '零') {
      let bridge = chars[start] == '零'
      let first = if bridge { start + 1 } else { start }
      let section = match upper_section(chars[first:i]) {
        Some(n) => n
        None => return Err("大写数字、拾佰仟或零的位置不正确")
      }
      let gap = previous_scale > 0 &&
        (previous_scale / scale > 10000 || section < 1000)
      // If the preceding section ends in zero, one bridging 零 may also be written.
      let optional_zero = previous_scale > 0 && previous_section % 10 == 0
      if (gap && !bridge) || (bridge && !gap && !optional_zero) {
        return Err("金额分节之间的零不正确")
      }
      yuan += section.to_int64() * scale.to_int64()
      previous_section = section
    }
    if scale == 1 {
      return match upper_fraction(chars[i + 1:], yuan) {
        Some(fraction) => Ok(yuan * 100L + fraction.to_int64())
        None => Err("元后应写整、正或规范的角分金额")
      }
    }
    previous_scale = scale
    start = i + 1
  }
  Err("大写金额缺少元或圆")
}
