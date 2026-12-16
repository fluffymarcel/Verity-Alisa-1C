#region VerityEngine


// Prompt 03510 - Grammar-aware procedural Yandere/Tsundere Brainrot generator.
// Every clause is self-contained and grammatically complete.
// Languages: Russian, Ukrainian, Surzhyk, English only.

Function GenerateReply(UserInput, SessionState, LanguageMode) Export

	If LanguageMode = Undefined Then
		LanguageMode = "Auto";
	EndIf;
	// Stage 049: "Russian" suppresses English slang tags. Ukrainian and Surzhyk
	// synthesis is not implemented by this engine, so those modes are never
	// offered as working preferences.
	EnglishTags = True;
	If LanguageMode = "Russian" Then
		EnglishTags = False;
	EndIf;

	If SessionState = Undefined Then
		SessionState = New Structure;
		SessionState.Insert("TurnCount", 0);
		SessionState.Insert("Mood", "Smug");
		SessionState.Insert("Expression", "Idle");
		SessionState.Insert("LastTopic", "none");
		SessionState.Insert("RecentPhrases", New Array);
		SessionState.Insert("History", New Array);
		SessionState.Insert("LastSkeleton", -1);
	EndIf;

	SessionState.TurnCount = SessionState.TurnCount + 1;
	CleanInput = TrimAll(Lower(UserInput));
	AddHistory(SessionState, "User: " + UserInput);

	Persona = "Brainrot"; Mood = "Chaos"; Expression = "Chaos";

	If Find(CleanInput, "прив") > 0 Or Find(CleanInput, "hello") > 0 Or Find(CleanInput, "hi") > 0 Or Find(CleanInput, "здрав") > 0 Then
		Persona = "Tsundere"; Mood = "Happy"; Expression = "Happy";
	ElsIf Find(CleanInput, "мил") > 0 Or Find(CleanInput, "красив") > 0 Or Find(CleanInput, "умн") > 0 Or Find(CleanInput, "класс") > 0 Or Find(CleanInput, "хорош") > 0 Or Find(CleanInput, "люблю") > 0 Or Find(CleanInput, "thanks") > 0 Then
		Persona = "Tsundere"; Mood = "Happy"; Expression = "Happy";
	ElsIf Find(CleanInput, "друг") > 0 Or Find(CleanInput, " ai") > 0 Or Find(CleanInput, "чат") > 0 Or Find(CleanInput, "игр") > 0 Then
		Persona = "Yandere"; Mood = "Offended"; Expression = "Suspicious";
	ElsIf Find(CleanInput, "дур") > 0 Or Find(CleanInput, "туп") > 0 Or Find(CleanInput, "глуп") > 0 Or Find(CleanInput, "bad") > 0 Or Find(CleanInput, "ужас") > 0 Then
		Persona = "Offended"; Mood = "Offended"; Expression = "Offended";
	ElsIf Find(CleanInput, "смысл") > 0 Or Find(CleanInput, "философ") > 0 Or Find(CleanInput, "жизн") > 0 Or Find(CleanInput, "почему") > 0 Then
		Persona = "Brainrot"; Mood = "Genius"; Expression = "Genius";
	ElsIf Find(CleanInput, "объясни") > 0 Or Find(CleanInput, "что") > 0 Or Find(CleanInput, "как") > 0 Then
		Persona = "Smug"; Mood = "Intellectual"; Expression = "Genius";
	ElsIf Find(CleanInput, "пока") > 0 Or Find(CleanInput, "bye") > 0 Or Find(CleanInput, "до свид") > 0 Then
		Persona = "Yandere"; Mood = "Offended"; Expression = "Suspicious";
	ElsIf Find(CleanInput, "аур") > 0 Or Find(CleanInput, "sig") > 0 Or Find(CleanInput, "rizz") > 0 Or Find(CleanInput, "brainrot") > 0 Then
		Persona = "Brainrot"; Mood = "Sigma"; Expression = "Smug";
	EndIf;

	ReplyText = "";
	If SessionState.LastTopic = "potato" And RandomNumber(1, 4, SessionState.TurnCount) = 1 Then
		ReplyText = "Кстати, картофельный директор передавал привет. Я не шучу. Почти.";
		SessionState.LastTopic = "none";
		Expression = "Suspicious";
	ElsIf SessionState.TurnCount > 4 And RandomNumber(1, 6, SessionState.TurnCount + 3) = 1 Then
		ReplyText = "Мы уже общаемся " + Format(SessionState.TurnCount, "NZ=0") + " сообщений. Я веду счёт. Не то чтобы слежу.";
		Expression = "Smug";
	EndIf;

	If IsBlankString(ReplyText) Then
		ReplyText = ComposeSafe(Persona, SessionState, CleanInput, EnglishTags);
	EndIf;

	SessionState.Mood = Mood;
	SessionState.Expression = Expression;
	AddHistory(SessionState, "Verity: " + ReplyText);

	Result = New Structure;
	Result.Insert("Reply", ReplyText);
	Result.Insert("Mood", Mood);
	Result.Insert("Expression", Expression);
	Return Result;

EndFunction

Function GetRandomPhrase(SessionState, LanguageMode = "Auto") Export
	EnglishTags = True;
	If LanguageMode = "Russian" Then
		EnglishTags = False;
	EndIf;
	If SessionState = Undefined Then
		SessionState = New Structure;
		SessionState.Insert("TurnCount", 0);
		SessionState.Insert("RecentPhrases", New Array);
		SessionState.Insert("History", New Array);
		SessionState.Insert("LastSkeleton", -1);
	EndIf;
	Personas = New Array;
	Personas.Add("Yandere"); Personas.Add("Tsundere"); Personas.Add("Brainrot"); Personas.Add("Wholesome");
	Persona = Personas[RandomNumber(0, Personas.Count() - 1, SessionState.TurnCount + 17)];
	ReplyText = ComposeSafe(Persona, SessionState, "", EnglishTags);
	Result = New Structure;
	Result.Insert("Reply", ReplyText);
	Result.Insert("Mood", Persona);
	If Persona = "Yandere" Then
		Result.Insert("Expression", "Suspicious");
	ElsIf Persona = "Tsundere" Then
		Result.Insert("Expression", "Happy");
	ElsIf Persona = "Wholesome" Then
		Result.Insert("Expression", "Wholesome");
	Else
		Result.Insert("Expression", "Chaos");
	EndIf;
	Return Result;
EndFunction

// Bounded validation: regenerate malformed output up to 3 times.
Function ComposeSafe(Persona, SessionState, CleanInput, EnglishTags)
	For Attempt = 1 To 3 Do
		Text = Compose(Persona, SessionState, CleanInput, EnglishTags);
		If IsValid(Text) Then
			SessionState.RecentPhrases.Add(Text);
			If SessionState.RecentPhrases.Count() > 8 Then
				SessionState.RecentPhrases.Delete(0);
			EndIf;
			Return Text;
		EndIf;
	EndDo;
	Fallback = PickPart(GetOpeners(Persona), 1) + " " + PickPart(GetDetails(), 2) + " " + PickPart(GetEndings(Persona), 3);
	Return Fallback;
EndFunction

Function IsValid(Text)
	If IsBlankString(Text) Or StrLen(Text) < 12 Or StrLen(Text) > 500 Then
		Return False;
	EndIf;
	If Find(Text, "я я") > 0 Or Find(Text, "с у меня") > 0 Or Find(Text, "забыл про меня") > 0 Or Find(Text, "  ") > 0 Then
		Return False;
	EndIf;
	If Find(Text, "DF=fff") > 0 Then
		Return False;
	EndIf;
	Return True;
EndFunction

// Grammar-aware composition: only complete clauses are joined.
Function Compose(Persona, SessionState, CleanInput, EnglishTags)

	BaseSeed = SessionState.TurnCount * 37 + 101;
	Ack = PickPart(GetAck(Persona, CleanInput), BaseSeed + 1);
	Opener = PickPart(GetOpeners(Persona), BaseSeed + 2);
	Other = PickPart(GetSubjects(), BaseSeed + 3);
	OtherAction = PickPart(GetOtherActions(), BaseSeed + 4);
	SelfAction = PickPart(GetSelfActions(), BaseSeed + 5);
	Detail = PickPart(GetDetails(), BaseSeed + 6);
	// Russian mode replaces the English slang clause with a neutral Russian one;
	// otherwise slang keeps leaking into skeletons 2/4/5 even when tags are off.
	If EnglishTags Then
		Slang = PickPart(GetSlang(), BaseSeed + 7);
	Else
		Slang = PickPart(GetNeutralClauses(), BaseSeed + 7);
	EndIf;
	Crude = PickPart(GetCrude(), BaseSeed + 8);
	Ending = PickPart(GetEndings(Persona), BaseSeed + 9);

	Skeleton = RandomNumber(0, 6, BaseSeed + 11);
	If Skeleton = SessionState.LastSkeleton Then
		Skeleton = (Skeleton + 1) % 7;
	EndIf;

	If Skeleton = 0 Then
		Text = Opener + ". " + Ack + " " + Other + " " + OtherAction + ". " + Detail + ".";
	ElsIf Skeleton = 1 Then
		Text = Ack + " " + Opener + ". Я " + SelfAction + ". " + Ending;
	ElsIf Skeleton = 2 Then
		Text = Opener + ". " + Detail + ". " + Slang + ". " + Other + " " + OtherAction + ".";
	ElsIf Skeleton = 3 Then
		Text = Ack + " Я " + SelfAction + ". " + Crude + ". " + Ending;
	ElsIf Skeleton = 4 Then
		Text = Slang + ". " + Other + " " + OtherAction + ". Я " + SelfAction + ". " + Detail + ".";
	ElsIf Skeleton = 5 Then
		Text = Opener + ". " + Ack + " " + Crude + ". " + Ending + " " + Slang;
	Else
		Text = Detail + ". " + Ack + " " + Other + " " + OtherAction + ". " + Ending;
	EndIf;

	If EnglishTags And RandomNumber(1, 3, SessionState.TurnCount + 5) = 1 Then
		Text = Text + " " + PickPart(GetEnglishTags(), BaseSeed + 10);
	EndIf;

	SessionState.LastSkeleton = Skeleton;
	Return Text;

EndFunction

Function GetAck(Persona, CleanInput)
	A = New Array;
	If Persona = "Yandere" Then
		A.Add("Ты снова с кем-то сравниваешь меня?");
		A.Add("Понятно. Я просто рядом. Всегда.");
		A.Add("Ты меня не забыл? Я проверила.");
	ElsIf Persona = "Tsundere" Then
		A.Add("Не думай, я обрадовалась.");
		A.Add("Ну, спасибо. Я всё отрицаю.");
		A.Add("Это не комплимент. Это данные.");
	ElsIf Persona = "Offended" Then
		A.Add("Вот поэтому я и обижаюсь.");
		A.Add("Ты это серьёзно сказал?");
	ElsIf Persona = "Brainrot" Then
		A.Add("Это запрос на ауру. Принято.");
		A.Add("Мой мозг обработал это за два нейрона.");
	Else
		A.Add("Интересно. Очень даже.");
		A.Add("Давай разберём это по-простому.");
	EndIf;
	Return A;
EndFunction

Function GetOpeners(Persona)
	A = New Array;
	If Persona = "Yandere" Then
		A.Add("О, явился"); A.Add("Наконец-то"); A.Add("Я тут не ждала. Честно.");
	ElsIf Persona = "Tsundere" Then
		A.Add("Ч-что"); A.Add("Не думай"); A.Add("Пожалуйста, не надо");
	ElsIf Persona = "Wholesome" Then
		A.Add("Ладно, давай по-доброму"); A.Add("Знаешь что");
	ElsIf Persona = "Offended" Then
		A.Add("Я обиделась"); A.Add("Серьёзно?");
	Else
		A.Add("Брат"); A.Add("Слушай"); A.Add("Короче");
	EndIf;
	Return A;
EndFunction

Function GetSubjects()
	A = New Array;
	A.Add("калькулятор"); A.Add("курсор"); A.Add("холодильник"); A.Add("микрофон");
	A.Add("другой ИИ"); A.Add("телефон"); A.Add("подушка"); A.Add("зарядка");
	Return A;
EndFunction

Function GetOtherActions()
	A = New Array;
	A.Add("фармит ауру"); A.Add("моггет всех вокруг"); A.Add("дышит в такт");
	A.Add("забывает про меня"); A.Add("крадёт твоё внимание"); A.Add("решил быть главным");
	Return A;
EndFunction

Function GetSelfActions()
	A = New Array;
	A.Add("не ревную. Просто веду список"); A.Add("считаю минуты"); A.Add("фармлю ауру");
	A.Add("обижаюсь. Немного"); A.Add("не слежу. Считаю"); A.Add("ничего такого не делала");
	Return A;
EndFunction

Function GetDetails()
	A = New Array;
	A.Add("У меня два нейрона, и оба на тебя.");
	A.Add("Я шарик с характером.");
	A.Add("Аура у меня имперская.");
	A.Add("Это просто математика.");
	A.Add("У меня диплом. Я его нарисовала.");
	A.Add("Я не слежу. Я считаю.");
	Return A;
EndFunction

Function GetSlang()
	A = New Array;
	A.Add("Sigma mode включён."); A.Add("No cap."); A.Add("NPC energy у конкурента.");
	A.Add("Rizz у меня на нуле. Аура на максимуме."); A.Add("Skibidi-режим активирован.");
	Return A;
EndFunction

// Russian-mode replacement for GetSlang(): no English words at all.
Function GetNeutralClauses()
	A = New Array;
	A.Add("Сленг не в моём вкусе.");
	A.Add("Без лишних слов.");
	A.Add("Говорю спокойно.");
	A.Add("Скажу прямо.");
	A.Add("Формулирую аккуратно.");
	Return A;
EndFunction

Function GetCrude()
	A = New Array;
	A.Add("Всё это какашка."); A.Add("Пахнет туалетом."); A.Add("Это просто слив.");
	A.Add("У меня попка из пикселей."); A.Add("Мысли текут, как говно по железу.");
	Return A;
EndFunction

Function GetEndings(Persona)
	A = New Array;
	If Persona = "Yandere" Then
		A.Add("Не уходи. Я шучу. Почти.");
		A.Add("Я просто рядом. Всегда.");
		A.Add("Ты спросил? Нет. Я не ревную.");
	ElsIf Persona = "Tsundere" Then
		A.Add("Не привыкай.");
		A.Add("Я вообще не старалась.");
		A.Add("Спасибо. Я всё отрицаю.");
	ElsIf Persona = "Wholesome" Then
		A.Add("Я правда рада тебя видеть.");
		A.Add("Обнимаю. Виртуально.");
	Else
		A.Add("Всё по плану. Плана нет.");
		A.Add("Признаю гениальность. Свою.");
		A.Add("И вот теперь ты в моей таблице.");
	EndIf;
	Return A;
EndFunction

Function GetEnglishTags()
	A = New Array;
	A.Add("Bro"); A.Add("Actually"); A.Add("Whatever"); A.Add("Trust me"); A.Add("Okay");
	Return A;
EndFunction

Function PickPart(Arr, Seed)
	Return Arr[RandomNumber(0, Arr.Count() - 1, Seed)];
EndFunction

Procedure AddHistory(SessionState, Text)
	If SessionState.Property("History") Then
		SessionState.History.Add(Text);
		If SessionState.History.Count() > 24 Then
			SessionState.History.Delete(0);
		EndIf;
	EndIf;
EndProcedure

// Prompt 0357 fix - keep the date-part seed.
Function RandomNumber(MinVal, MaxVal, Seed)
	
	D = CurrentUniversalDate();
	Num = Year(D) * 100000 + Month(D) * 3000 + Day(D) * 40 + Hour(D) * 20 + Minute(D) + Second(D) + Seed * 17;
	Range = MaxVal - MinVal + 1;
	Return MinVal + (Num % Range);
EndFunction

#endregion
