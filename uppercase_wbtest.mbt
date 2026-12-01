///|
test "uppercase yuan, group boundaries and cents" {
  let cases : Array[(String, Int64)] = [
    ("零元整", 0L),
    ("壹圆正", 100L),
    ("零元叁分", 3L),
    ("零元零叁分", 3L),
    ("零元伍角整", 50L),
    ("壹元伍角", 150L),
    ("壹元伍角贰分", 152L),
    ("壹元零贰分", 102L),
    ("壹拾元零伍角正", 1050L),
    ("壹佰零贰元整", 10200L),
    ("壹仟零壹拾元陆角", 101060L),
    ("壹万元正", 1000000L),
    ("壹万零叁元整", 1000300L),
    ("壹拾万柒仟元整", 10700000L),
    ("壹拾万零柒仟元整", 10700000L),
    ("壹亿零壹仟元整", 10000100000L),
    ("壹亿零壹万零壹元整", 10001000100L),
    (
      "玖仟玖佰玖拾玖亿玖仟玖佰玖拾玖万玖仟玖佰玖拾玖元玖角玖分",
      99999999999999L,
    ),
  ]
  for pair in cases {
    let (text, expected) = pair
    assert_eq(uppercase_cents(text), Ok(expected))
  }
}

///|
test "ambiguous shorthand, misplaced zeros and extra units are rejected" {
  let invalid = [
    "", "整", "元整", "壹元", "伍角", "壹佰贰元整", "壹仟贰元整",
    "壹拾贰拾元整", "壹仟零贰佰元整", "壹拾零贰元整", "壹壹元整",
    "拾元整", "壹拾佰元整", "零壹元整", "壹佰零零贰元整", "壹佰零元整",
    "壹万零元整", "壹万壹元整", "壹亿壹万壹元整", "壹亿万整",
    "壹万元元整", "壹万亿元整", "壹亿元零元整", "壹亿壹亿元整",
    "壹兆元整", "一元整", "壹元伍分", "壹元零伍角", "壹元零角",
    "壹元伍角零分", "壹元伍角叁分整", "壹元零零叁分", "壹元整整",
  ]
  for text in invalid {
    match uppercase_cents(text) {
      Err(_) => ()
      Ok(value) => fail("unexpected amount for \{text}: \{value}")
    }
  }
}
