///|
#derive(ToJson)
pub(all) struct AmountReading {
  raw : String
  fen : String?
  reason : String?
}

///|
#derive(ToJson)
pub(all) struct QuoteComparison {
  status : String
  original : AmountReading
  entered : AmountReading
}

///|
/// Parse an exact nonnegative amount; return ambiguous or unsupported input for review.
pub fn read_amount(raw : String) -> AmountReading {
  let trimmed = raw.trim()
  let value = match trimmed.strip_prefix("人民币") {
    Some(rest) => rest.trim().to_owned()
    None => trimmed.to_owned()
  }
  let parsed = if value == "" {
    Err("缺少金额")
  } else if ["约", "不超过", "不少于", "至", "以上", "以下"].any(fn(
      word,
    ) {
      value.contains(word)
    }) {
    Err("原文含估算、范围或上下限")
  } else if value.iter().any(fn(ch) { ch >= '0' && ch <= '9' }) {
    decimal_cents(value)
  } else {
    uppercase_cents(value)
  }
  match parsed {
    Ok(fen) => { raw, fen: Some(fen.to_string()), reason: None, }
    Err(reason) => { raw, fen: None, reason: Some(reason), }
  }
}

///|
pub fn check_quote(original : String, entered : String) -> QuoteComparison {
  let left = read_amount(original)
  let right = read_amount(entered)
  let status = match (left.fen, right.fen) {
    (Some(a), Some(b)) => if a == b { "一致" } else { "不一致" }
    _ => "需要复核"
  }
  { status, original: left, entered: right, }
}

///|
#export_name("checkQuote")
pub fn check_json(original : String, entered : String) -> String {
  @json.ToJson::to_json(check_quote(original, entered)).stringify()
}
