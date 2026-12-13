//! VERITY ALISA AI — pure offline core.
//! Deterministic, grammar-aware procedural generation. No network, no external model.

#[derive(Debug, Clone, Copy, PartialEq, Eq)]
pub enum Intent {
    Greeting,
    Compliment,
    Jealousy,
    Insult,
    Philosophy,
    Question,
    Farewell,
    Slang,
    Unknown,
}

pub fn detect_intent(input: &str) -> Intent {
    let s = input.to_lowercase();
    if ["прив", "hello", "hi", "здрав"]
        .iter()
        .any(|k| s.contains(k))
    {
        return Intent::Greeting;
    }
    if ["мил", "красив", "умн", "класс", "люблю", "хорош"]
        .iter()
        .any(|k| s.contains(k))
    {
        return Intent::Compliment;
    }
    if ["друг", " ai", "чат", "игр"].iter().any(|k| s.contains(k)) {
        return Intent::Jealousy;
    }
    if ["дур", "туп", "глуп", "ужас", "bad"]
        .iter()
        .any(|k| s.contains(k))
    {
        return Intent::Insult;
    }
    if ["смысл", "философ", "жизн", "почему"]
        .iter()
        .any(|k| s.contains(k))
    {
        return Intent::Philosophy;
    }
    if ["пока", "bye", "до свид"].iter().any(|k| s.contains(k)) {
        return Intent::Farewell;
    }
    if ["аур", "sigma", "rizz", "skibidi", "brainrot"]
        .iter()
        .any(|k| s.contains(k))
    {
        return Intent::Slang;
    }
    if s.contains('?') || ["что", "как", "объясни"].iter().any(|k| s.contains(k)) {
        return Intent::Question;
    }
    Intent::Unknown
}

#[derive(Debug, Clone)]
pub struct Session {
    pub turns: Vec<String>,
    pub topic: Option<String>,
    pub max_turns: usize,
}

impl Session {
    pub fn new(max_turns: usize) -> Self {
        Self {
            turns: Vec::new(),
            topic: None,
            max_turns,
        }
    }
    pub fn remember(&mut self, text: &str) {
        self.turns.push(text.to_string());
        if self.turns.len() > self.max_turns {
            self.turns.remove(0);
        }
    }
    pub fn is_repeat(&self, text: &str) -> bool {
        self.turns.last().map(|t| t == text).unwrap_or(false)
    }
}

#[derive(Debug, Clone, PartialEq, Eq)]
pub struct Reply {
    pub text: String,
    pub mood: &'static str,
    pub expression: &'static str,
}

/// Controlled arithmetic parser: + - * / parentheses, decimals, unary minus.
/// No eval, no dynamic code execution.
pub fn calculate(input: &str) -> Result<f64, String> {
    struct Parser<'a> {
        chars: Vec<char>,
        pos: usize,
        _src: &'a str,
    }
    impl<'a> Parser<'a> {
        fn peek(&self) -> Option<char> {
            self.chars.get(self.pos).copied()
        }
        fn skip(&mut self) {
            while self.peek() == Some(' ') {
                self.pos += 1;
            }
        }
        fn expr(&mut self) -> Result<f64, String> {
            let mut v = self.term()?;
            loop {
                self.skip();
                match self.peek() {
                    Some('+') => {
                        self.pos += 1;
                        v += self.term()?;
                    }
                    Some('-') => {
                        self.pos += 1;
                        v -= self.term()?;
                    }
                    _ => return Ok(v),
                }
            }
        }
        fn term(&mut self) -> Result<f64, String> {
            let mut v = self.factor()?;
            loop {
                self.skip();
                match self.peek() {
                    Some('*') => {
                        self.pos += 1;
                        v *= self.factor()?;
                    }
                    Some('/') => {
                        self.pos += 1;
                        let d = self.factor()?;
                        if d.abs() < 1e-12 {
                            return Err("division by zero".into());
                        }
                        v /= d;
                    }
                    _ => return Ok(v),
                }
            }
        }
        fn factor(&mut self) -> Result<f64, String> {
            self.skip();
            if self.peek() == Some('-') {
                self.pos += 1;
                return Ok(-self.factor()?);
            }
            if self.peek() == Some('+') {
                self.pos += 1;
                return self.factor();
            }
            if self.peek() == Some('(') {
                self.pos += 1;
                let v = self.expr()?;
                self.skip();
                if self.peek() != Some(')') {
                    return Err("missing closing parenthesis".into());
                }
                self.pos += 1;
                return Ok(v);
            }
            let start = self.pos;
            while let Some(c) = self.peek() {
                if c.is_ascii_digit() || c == '.' {
                    self.pos += 1;
                } else {
                    break;
                }
            }
            if start == self.pos {
                return Err("expected number".into());
            }
            let token: String = self.chars[start..self.pos].iter().collect();
            token.parse::<f64>().map_err(|_| "invalid number".into())
        }
    }
    let mut p = Parser {
        chars: input.chars().collect(),
        pos: 0,
        _src: input,
    };
    let value = p.expr()?;
    p.skip();
    if p.pos != p.chars.len() {
        return Err("unexpected trailing input".into());
    }
    Ok(value)
}

pub fn count_words(text: &str) -> usize {
    text.split_whitespace().count()
}

pub fn respond(input: &str, session: &mut Session) -> Reply {
    let intent = detect_intent(input);
    let seed = session.turns.len() + input.len();
    session.remember(input);
    let (mood, expression) = match intent {
        Intent::Greeting => ("Happy", "Happy"),
        Intent::Compliment => ("Overconfident", "Smug"),
        Intent::Jealousy => ("Offended", "Suspicious"),
        Intent::Insult => ("Offended", "Offended"),
        Intent::Philosophy => ("Genius", "Genius"),
        Intent::Farewell => ("Offended", "Suspicious"),
        Intent::Slang => ("Chaos", "Chaos"),
        Intent::Question | Intent::Unknown => ("Intellectual", "Genius"),
    };
    let openers = ["О, явился", "Слушай", "Ну вообще-то"];
    let thoughts = [
        "У меня два нейрона, и оба на тебя.",
        "Я шарик с характером.",
        "Аура у меня имперская.",
    ];
    let endings = [
        "Не привыкай.",
        "Я не ревную. Просто веду список.",
        "Всё по плану. Плана нет.",
    ];
    let text = format!(
        "{}. {} {}",
        openers[seed % openers.len()],
        thoughts[(seed / 3) % thoughts.len()],
        endings[(seed / 7) % endings.len()]
    );
    Reply {
        text,
        mood,
        expression,
    }
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn calculator_basics() {
        assert_eq!(calculate("2+3*4"), Ok(14.0));
        assert_eq!(calculate("(2+3)*4"), Ok(20.0));
        assert_eq!(calculate("-5+2"), Ok(-3.0));
        assert!((calculate("1.5/2").unwrap() - 0.75).abs() < 1e-9);
    }

    #[test]
    fn calculator_rejects_bad_input() {
        assert!(calculate("1/0").is_err());
        assert!(calculate("2+").is_err());
        assert!(calculate("2 3").is_err());
    }

    #[test]
    fn intent_and_reply() {
        let mut s = Session::new(8);
        let r = respond("Привет, Верити!", &mut s);
        assert_eq!(r.mood, "Happy");
        assert!(r.text.len() > 10);
        assert_eq!(s.turns.len(), 1);
    }

    #[test]
    fn memory_is_bounded() {
        let mut s = Session::new(2);
        s.remember("a");
        s.remember("b");
        s.remember("c");
        assert_eq!(s.turns.len(), 2);
        assert_eq!(s.turns[0], "b");
    }

    #[test]
    fn text_utils() {
        assert_eq!(count_words("a b  c"), 3);
    }
}
