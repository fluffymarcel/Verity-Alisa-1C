#region VerityMascotCatalog

// Stage 059 - friendly Verity mascot catalog.
// The active mascot is a friendly yellow spherical AI companion. Exactly twelve
// coherent expressions are exposed. Historical Stage 049 expression names are
// mapped to the closest friendly expression so stored conversations keep
// rendering after the redesign.

Function ExpressionNames() Export
	A = New Array;
	A.Add("Idle");
	A.Add("Happy");
	A.Add("Excited");
	A.Add("Curious");
	A.Add("Thinking");
	A.Add("Confused");
	A.Add("Smug");
	A.Add("Laughing");
	A.Add("Sleepy");
	A.Add("Surprised");
	A.Add("Mischievous");
	A.Add("Sad");
	Return A;
EndFunction

Function IsKnownExpression(Value) Export
	If TypeOf(Value) <> Type("String") Then
		Return False;
	EndIf;
	Names = ExpressionNames();
	idx = 0;
	While idx < Names.Count() Do
		If Names[idx] = Value Then
			Return True;
		EndIf;
		idx = idx + 1;
	EndDo;
	Return False;
EndFunction

Function NormalizeExpression(Value) Export
	If TypeOf(Value) <> Type("String") Then
		Return "Idle";
	EndIf;
	V = TrimAll(Value);
	If IsKnownExpression(V) Then
		Return V;
	EndIf;
	// Legacy-safe mapping from the pre-Stage-059 twelve expressions.
	If V = "Suspicious" Then
		Return "Smug";
	ElsIf V = "Offended" Then
		Return "Sad";
	ElsIf V = "EvilGrin" Then
		Return "Mischievous";
	ElsIf V = "Wholesome" Then
		Return "Happy";
	ElsIf V = "Chaos" Then
		Return "Laughing";
	ElsIf V = "Genius" Then
		Return "Thinking";
	ElsIf V = "Shocked" Then
		Return "Surprised";
	EndIf;
	Return "Idle";
EndFunction

Function Description(Expression) Export
	E = NormalizeExpression(Expression);
	If E = "Happy" Then
		Return "Сияет, как жёлтое солнышко: рада помочь с контентом.";
	ElsIf E = "Excited" Then
		Return "Готова придумывать мемы, посты и целые вселенные!";
	ElsIf E = "Curious" Then
		Return "Наклоняет голову и уточняет детали, чтобы попасть в вайб.";
	ElsIf E = "Thinking" Then
		Return "Собирает идею по кусочкам и проверяет факты.";
	ElsIf E = "Confused" Then
		Return "Честно признаётся, что запрос пока слишком туманный.";
	ElsIf E = "Smug" Then
		Return "Уверенная улыбка мастера контент-цеха.";
	ElsIf E = "Laughing" Then
		Return "Смеётся над собственной шуткой и уже готовит следующую.";
	ElsIf E = "Sleepy" Then
		Return "Тихонько зевает: пора сделать паузу и сохранить черновики.";
	ElsIf E = "Surprised" Then
		Return "Ого! Неожиданный поворот — и это интересно.";
	ElsIf E = "Mischievous" Then
		Return "Хитрая улыбка: готовит безобидную шалость, без острых клыков.";
	ElsIf E = "Sad" Then
		Return "Немного грустит, но уже ищет, как всё поправить.";
	EndIf;
	Return "Спокойная дружелюбная жёлтая сфера VERITY готова к работе.";
EndFunction

Function LegacyMapping() Export
	M = New Structure;
	M.Insert("Suspicious", "Smug");
	M.Insert("Offended", "Sad");
	M.Insert("EvilGrin", "Mischievous");
	M.Insert("Wholesome", "Happy");
	M.Insert("Chaos", "Laughing");
	M.Insert("Genius", "Thinking");
	M.Insert("Shocked", "Surprised");
	Return M;
EndFunction

Function ComplianceSummary() Export
	Return "friendly-yellow-sphere|expressions=12|fangs=no|claws=no|horror=no|artwork-free-fallback=yes";
EndFunction

#endregion
