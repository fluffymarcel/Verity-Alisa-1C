#region VerityContentStudioService

// Stage 059 - native AI Content Studio workflows.
// Text factories run on the truthful local creative engine (provider label
// LocalCreativeEngine). Image generation is delegated to the provider-neutral
// image provider; Mock is MOCK ONLY and OpenAI is REAL but unverified until an
// operator provisions the credential and validates a live call.

Function NewResult() Export
	R = New Structure;
	R.Insert("Success", False);
	R.Insert("ErrorCode", "");
	R.Insert("Error", "");
	R.Insert("ContentId", "");
	R.Insert("Title", "");
	R.Insert("Output", "");
	R.Insert("PreviewPath", "");
	R.Insert("StatusText", "");
	R.Insert("Records", New Array());
	R.Insert("BatchCount", 0);
	R.Insert("UsageUnits", 0);
	R.Insert("IsMock", False);
	R.Insert("Classification", "");
	R.Insert("ExportedPath", "");
	R.Insert("ExportFormat", "");
	R.Insert("Provider", "");
	R.Insert("PackId", "");
	R.Insert("Width", 0);
	R.Insert("Height", 0);
	R.Insert("TextContentId", "");
	R.Insert("ImageContentId", "");
	R.Insert("ImageProvider", "");
	R.Insert("ImageClassification", "");
	R.Insert("ImageErrorCode", "");
	R.Insert("ImageIsMock", False);
	R.Insert("Caption", "");
	R.Insert("VisualPrompt", "");
	R.Insert("ChaosMode", "");
	R.Insert("ChaosSeed", "");
	R.Insert("ChaosTopic", "");
	Return R;
EndFunction

Function Fail(Code, Detail)
	R = NewResult();
	R.ErrorCode = Code;
	R.Error = Detail;
	R.StatusText = Code + ": " + Detail;
	Return R;
EndFunction

Function CleanInput(Value, MaxLen)
	If TypeOf(Value) <> Type("String") Then
		Return "";
	EndIf;
	T = TrimAll(Value);
	T = StrReplace(T, Chars.CR, " ");
	T = StrReplace(T, Chars.Tab, " ");
	While Find(T, Chars.LF + Chars.LF) > 0 Do
		T = StrReplace(T, Chars.LF + Chars.LF, Chars.LF);
	EndDo;
	If StrLen(T) > MaxLen Then
		T = Left(T, MaxLen);
	EndIf;
	Return T;
EndFunction

Function SingleLine(Value, MaxLen)
	If TypeOf(Value) <> Type("String") Then
		Return "";
	EndIf;
	T = TrimAll(Value);
	T = StrReplace(T, Chars.CR, " ");
	T = StrReplace(T, Chars.LF, " ");
	T = StrReplace(T, Chars.Tab, " ");
	While Find(T, "  ") > 0 Do
		T = StrReplace(T, "  ", " ");
	EndDo;
	If StrLen(T) > MaxLen Then
		T = Left(T, MaxLen);
	EndIf;
	Return T;
EndFunction

Function DetectLanguage(Text)
	L = Lower(Text);
	If Find(L, "ї") > 0 Or Find(L, "є") > 0 Or Find(L, "ґ") > 0 Or Find(L, "і") > 0 Then
		Return "Ukrainian";
	EndIf;
	If Find(L, "ы") > 0 Or Find(L, "э") > 0 Or Find(L, "ё") > 0 Or Find(L, "а") > 0 Or Find(L, "о") > 0 Then
		Return "Russian";
	EndIf;
	Return "English";
EndFunction

Function PickVariant(Seed, Variants)
	If TypeOf(Variants) <> Type("Array") Or Variants.Count() = 0 Then
		Return "";
	EndIf;
	idx = Seed;
	While idx >= Variants.Count() Do
		idx = idx - Variants.Count();
	EndDo;
	While idx < 0 Do
		idx = idx + Variants.Count();
	EndDo;
	Return Variants[idx];
EndFunction

Function SeedFor(Text)
	N = VerityContentStudioCore.Counter() + StrLen(Text);
	Return N;
EndFunction

Function Hashtags(Text)
	Clean = Lower(Text);
	Clean = StrReplace(Clean, " ", "_");
	Tags = "";
	If Find(Clean, "мем") > 0 Or Find(Clean, "meme") > 0 Then Tags = Tags + " #мем"; EndIf;
	If Find(Clean, "кот") > 0 Or Find(Clean, "cat") > 0 Then Tags = Tags + " #коты"; EndIf;
	If Find(Clean, "ai") > 0 Or Find(Clean, "ии") > 0 Or Find(Clean, "ші") > 0 Then Tags = Tags + " #AI"; EndIf;
	Return "#VerityContent #Креатив #Контент" + Tags;
EndFunction

Function QuickSlop(Topic, Format, LanguageMode = "Auto", VariationSeed = 0) Export
	T = CleanInput(Topic, 2000);
	F = CleanInput(Format, 40);
	If IsBlankString(F) Then
		F = "Post";
	EndIf;
	If IsBlankString(T) Then
		Return Fail("EmptyTopic", "Укажите тему или идею для Quick Slop.");
	EndIf;
	Lang = DetectLanguage(T);
	If LanguageMode = "Russian" Then
		Lang = "Russian";
	ElsIf LanguageMode = "Ukrainian" Then
		Lang = "Ukrainian";
	EndIf;
	Seed = SeedFor(T);
	If TypeOf(VariationSeed) = Type("Number") And VariationSeed <> 0 Then
		Seed = Seed + Int(VariationSeed) * 13;
	EndIf;
	Body = "";
	If Lang = "Ukrainian" Then
		Hooks = New Array;
		Hooks.Add("Гаразд, ось ідея, яка виглядає як ранкова кава: бадьоро і без зайвого пафосу.");
		Hooks.Add("Тримай свіжий контент-слоп: соковито, доречно і майже без хаосу.");
		Hooks.Add("Verity вже нагріла креативні нейрони — ось що вийшло.");
		Body = PickVariant(Seed, Hooks) + Chars.LF
			+ "Тема: " + T + Chars.LF + Chars.LF
			+ "Гачок: «" + SingleLine(T, 90) + " — а що, якщо подивитися на це з усмішкою?»" + Chars.LF
			+ "Ідея: коротко розкрий тему трьома тезами, додай один несподіваний приклад і залиш читачеві запитання." + Chars.LF
			+ "Заклик: збережи ідею або напиши, що додати у наступний допис." + Chars.LF
			+ "Промпт для зображення: friendly yellow spherical mascot explaining " + SingleLine(T, 120) + ", warm studio lighting, clean composition, no text artifacts" + Chars.LF
			+ Hashtags(T);
	ElsIf Lang = "Russian" Then
		Hooks = New Array;
		Hooks.Add("Держи свежий контент-слоп: сочно, по делу и почти без хаоса.");
		Hooks.Add("Verity уже разогрела креативные нейроны — вот что получилось.");
		Hooks.Add("Коротко, дружелюбно и с улыбкой: идея готова к публикации вручную.");
		Body = PickVariant(Seed, Hooks) + Chars.LF
			+ "Тема: " + T + Chars.LF + Chars.LF
			+ "Хук: «" + SingleLine(T, 90) + " — а что, если посмотреть на это с улыбкой?»" + Chars.LF
			+ "Идея: раскрой тему тремя тезисами, добавь один неожиданный пример и закончи вопросом к читателю." + Chars.LF
			+ "Призыв: сохрани идею или напиши, что добавить в следующий выпуск." + Chars.LF
			+ "Промпт для картинки: friendly yellow spherical mascot explaining " + SingleLine(T, 120) + ", warm studio lighting, clean composition, no text artifacts" + Chars.LF
			+ Hashtags(T);
	Else
		Hooks = New Array;
		Hooks.Add("Fresh content slop incoming: bright, useful and only slightly chaotic.");
		Hooks.Add("Verity warmed up the creative neurons - here is a ready-to-adapt idea.");
		Hooks.Add("Short, friendly and honest: polish it and publish manually.");
		Body = PickVariant(Seed, Hooks) + Chars.LF
			+ "Topic: " + T + Chars.LF + Chars.LF
			+ "Hook: '" + SingleLine(T, 90) + " - what if we look at it with a smile?'" + Chars.LF
			+ "Idea: unpack the topic in three points, add one unexpected example and finish with a question." + Chars.LF
			+ "Call to action: save the idea or reply with what to improve next." + Chars.LF
			+ "Image prompt: friendly yellow spherical mascot explaining " + SingleLine(T, 120) + ", warm studio lighting, clean composition, no text artifacts" + Chars.LF
			+ Hashtags(T);
	EndIf;
	Rec = VerityContentStudioCore.NewRecord();
	Rec.Type = "QuickSlop";
	Rec.Title = "Quick Slop (" + F + "): " + VerityContentStudioCore.TitleFromText(T, "Idea");
	Rec.Prompt = T;
	Rec.Provider = "LocalCreativeEngine";
	Rec.Model = "verity-creative-v1";
	Rec.Parameters = "format=" + F + ";language=" + Lang;
	Rec.Category = "Quick Slop";
	Rec.Tags = F + ", quick-slop, " + Lang;
	Rec.Body = Body;
	Rec.GeneratedBy = "Local";
	Rec.UsageUnits = 0;
	Rec = VerityContentStudioCore.CreateRecord(Rec);
	VerityContentStudioCore.TouchGenerated();
	R = NewResult();
	R.Success = True;
	R.ContentId = Rec.Id;
	R.Title = Rec.Title;
	R.Output = Body;
	R.StatusText = "Quick Slop готов: " + Rec.Id + " (локальный творческий движок)";
	R.Classification = "REAL-LOCAL";
	R.BatchCount = 1;
	R.Records.Add(Rec);
	Return R;
EndFunction

Function ToBoolFlag(Value) Export
	If TypeOf(Value) = Type("Boolean") Then
		Return Value;
	EndIf;
	If TypeOf(Value) = Type("Number") Then
		Return Value <> 0;
	EndIf;
	S = Upper(TrimAll(String(Value)));
	Return S = "TRUE" Or S = "1" Or S = "YES" Or S = "TAK" Or S = "SO";
EndFunction

Function VisualPromptFor(Topic, VariationSeed = 0) Export
	T = SingleLine(TrimAll(Topic), 220);
	Angles = New Array;
	Angles.Add("warm studio lighting, soft golden highlights, gentle smile");
	Angles.Add("bright playful composition, clean pastel background, friendly pose");
	Angles.Add("cinematic soft focus, cozy atmospheric glow, polished 3D look");
	Angles.Add("editorial illustration style, crisp lighting, balanced negative space");
	Seed = SeedFor(T);
	If TypeOf(VariationSeed) = Type("Number") And VariationSeed <> 0 Then
		Seed = Seed + Int(VariationSeed) * 17;
	EndIf;
	Return "friendly yellow spherical AI companion Verity, smooth golden-yellow surface, large expressive dark eyes, small curved friendly smile, subtle rosy cheeks, "
		+ PickVariant(Seed, Angles) + ", scene: " + T
		+ ", clean composition, no text artifacts, no fangs, no claws, no horror";
EndFunction

Function FunnyCaption(Topic, Lang, VariationSeed = 0) Export
	T = SingleLine(TrimAll(Topic), 90);
	Seed = SeedFor(T);
	If TypeOf(VariationSeed) = Type("Number") And VariationSeed <> 0 Then
		Seed = Seed + Int(VariationSeed) * 7;
	EndIf;
	If Lang = "Ukrainian" Then
		Lines = New Array;
		Lines.Add("Verity СЃС…РІР°Р»РёР»Р° С–РґРµСЋ: РЅС– С–РєР»С–РІ, РјР°РєСЃРёРјСѓРј РґСЂСѓР¶РЅСЊРѕРіРѕ С…Р°РѕСЃСѓ.");
		Lines.Add("РЎСЋСЂРїСЂРёР·: '" + T + "' РІРёСЏРІРёРІСЃСЏ РґРёРІРѕ РјРёР»РёРј.");
		Lines.Add("РћРґРЅР° Р¶РѕРІС‚Р° СЃС„РµСЂР°, РѕРґРЅР° СЃРјС–Р»Р° РґСѓРјРєР° Р№ РґРёРІРѕ РґРѕР±СЂРёР№ РїС–РґРїРёСЃ.");
	ElsIf Lang = "Russian" Then
		Lines = New Array;
		Lines.Add("Verity РѕРґРѕР±СЂРёР»Р° РёРґРµСЋ: РЅРё РєР»С‹РєРѕРІ, РјР°РєСЃРёРјСѓРј РґСЂСѓР¶РµР»СЋР±РЅРѕРіРѕ С…Р°РѕСЃР°.");
		Lines.Add("РџРѕРІРѕСЂРѕС‚: '" + T + "' РѕРєР°Р·Р°Р»СЃСЏ РЅР° РґРёРІРѕ РґРѕР±СЂС‹Рј.");
		Lines.Add("РћРґРЅР° Р¶С‘Р»С‚Р°СЏ СЃС„РµСЂР°, РѕРґРЅР° СЃРјРµР»Р°СЏ РјС‹СЃР»СЊ Рё РїРѕРґРѕР·СЂРёС‚РµР»СЊРЅРѕ С…РѕСЂРѕС€Р°СЏ РїРѕРґРїРёСЃСЊ.");
	Else
		Lines = New Array;
		Lines.Add("Verity approved this idea: zero fangs, maximum chaotic charm.");
		Lines.Add("Plot twist: '" + T + "' turned out to be surprisingly wholesome.");
		Lines.Add("One yellow sphere, one bold idea, and a suspiciously good caption.");
	EndIf;
	Return PickVariant(Seed, Lines);
EndFunction
Function QuickSlopStudio(Topic, Format, LanguageMode = "Auto", IncludeImage = True, VariationSeed = 0, ConfirmPaid = True) Export
	Q = QuickSlop(Topic, Format, LanguageMode, VariationSeed);
	If Not Q.Success Then
		Return Q;
	EndIf;
	TextRec = Q.Records[0];
	Lang = ExtractParam(TextRec.Parameters, "language=");
	Visual = VisualPromptFor(TextRec.Prompt, VariationSeed);
	Caption = FunnyCaption(TextRec.Prompt, Lang, VariationSeed);
	Combined = Q.Output + Chars.LF + Chars.LF + "Caption: " + Caption + Chars.LF + "Visual prompt: " + Visual;
	TextRec.Body = Combined;
	TextRec.Parameters = TextRec.Parameters + ";variation=" + String(VariationSeed);
	TextRec.PackId = TextRec.Id;
	VerityContentStudioCore.UpdateRecord(TextRec);
	TextId = TextRec.Id;
	R = Q;
	R.PackId = TextId;
	R.Output = Combined;
	R.StatusText = "Quick Slop text and visual prompt ready: " + TextId;
	R.Classification = "REAL-LOCAL";
	R.TextContentId = TextId;
	R.ImageContentId = "";
	R.ImageProvider = "";
	R.ImageClassification = "";
	R.ImageErrorCode = "";
	R.Caption = Caption;
	R.VisualPrompt = Visual;
	R.Records.Clear();
	R.Records.Add(TextRec);
	If ToBoolFlag(IncludeImage) Then
		Img = GenerateImageContent(Visual, "", "", "", 0, 0, ConfirmPaid);
		If Img.Success Then
			ImgRec = VerityContentStudioCore.LoadRecord(Img.ContentId);
			ImgRec.PackId = TextId;
			VerityContentStudioCore.UpdateRecord(ImgRec);
		EndIf;
		R.ImageProvider = Img.Provider;
		R.ImageClassification = Img.Classification;
		R.ImageErrorCode = Img.ErrorCode;
		R.ImageIsMock = Img.IsMock;
		If Img.Success Then
			R.ImageContentId = Img.ContentId;
			R.PreviewPath = Img.PreviewPath;
			R.IsMock = Img.IsMock;
			R.Classification = Img.Classification;
			R.UsageUnits = Img.UsageUnits;
			R.Output = Combined + Chars.LF + Chars.LF + "Image: " + Img.StatusText;
			R.StatusText = "Quick Slop pack ready (" + TextId + " + " + Img.ContentId + "): " + Img.Classification;
			R.TextContentId = TextId;
			R.PackId = TextId;
			R.ContentId = TextId;
			If Img.Records.Count() > 0 Then
				R.Records.Add(Img.Records[0]);
			EndIf;
		Else
			R.Output = Combined + Chars.LF + Chars.LF + "Image not generated (" + Img.ErrorCode + "): " + Img.Error
				+ Chars.LF + "Text, visual prompt and caption are saved. Configure an image provider to generate real images.";
			R.StatusText = "Quick Slop text ready (" + TextId + "); image not generated: " + Img.ErrorCode;
			R.TextContentId = TextId;
			R.ContentId = TextId;
			TextStored = VerityContentStudioCore.LoadRecord(TextId);
			TextStored.Body = R.Output;
			VerityContentStudioCore.UpdateRecord(TextStored);
			If Img.Records.Count() > 0 Then
				R.Records.Add(Img.Records[0]);
			EndIf;
		EndIf;
	EndIf;
	Return R;
EndFunction

Function RandomChaos(SeedValue = 0, IncludeImage = False) Export
	Seed = 0;
	If TypeOf(SeedValue) = Type("Number") Then
		Seed = Int(SeedValue);
	EndIf;
	If Seed <= 0 Then
		Seed = SeedFor(String(CurrentUniversalDate()) + String(CurrentDate()));
	EndIf;
	Topics = New Array;
	Topics.Add("A yellow AI creature accidentally becomes the president of Mars");
	Topics.Add("Verity opens a very serious bakery for confused robots");
	Topics.Add("A friendly yellow sphere tries to explain quantum cats");
	Topics.Add("Mars declares a national holiday for polite AI companions");
	Topics.Add("Verity runs for mayor of the Moon on a promise of better snacks");
	Topic = PickVariant(Seed, Topics);
	Modes = New Array;
	Modes.Add("QuickSlop");
	Modes.Add("Meme");
	Modes.Add("SocialPost");
	Modes.Add("Character");
	Modes.Add("Story");
	Mode = PickVariant(Seed + 3, Modes);
	If Mode = "Meme" Then
		R = MemeFactory(Topic, "WHEN THE PLANET VOTES", "for the yellow sphere", "Auto");
	ElsIf Mode = "SocialPost" Then
		R = SocialMediaFactory("Telegram", Topic, "playful", "1", "Auto");
	ElsIf Mode = "Character" Then
		R = CharacterStudio("Verity Chaos", "curious, funny, kind", "Mars campaign trail", "Auto");
	ElsIf Mode = "Story" Then
		R = StoryGenerator("comedy", "Verity", Topic, "short", "Auto");
	Else
		R = QuickSlopStudio(Topic, "Post", "Auto", IncludeImage, Seed);
	EndIf;
	R.ChaosMode = Mode;
	R.ChaosSeed = String(Seed);
	R.ChaosTopic = Topic;
	If Mode <> "QuickSlop" Then
		R.Caption = FunnyCaption(Topic, "English", Seed);
		R.VisualPrompt = VisualPromptFor(Topic, Seed);
		R.Output = "RANDOM CHAOS [" + Mode + " | seed=" + String(Seed) + "]" + Chars.LF + "Caption: " + R.Caption + Chars.LF + R.Output;
	EndIf;
	If ToBoolFlag(IncludeImage) And IsBlankString(R.PreviewPath) Then
		Img = GenerateImageContent(R.VisualPrompt, "", "", "", 0, 0, True, True);
		R.ImageProvider = Img.Provider;
		R.ImageClassification = Img.Classification;
		R.ImageErrorCode = Img.ErrorCode;
		If Img.Success Then
			R.PreviewPath = Img.PreviewPath;
			R.ImageContentId = Img.ContentId;
			R.Classification = Img.Classification;
			R.StatusText = "Random Chaos [" + Mode + "]: " + Img.Classification + " | " + Img.StatusText;
			If Img.Records.Count() > 0 Then
				R.Records.Add(Img.Records[0]);
			EndIf;
		Else
			R.StatusText = "Random Chaos [" + Mode + "]: image not generated (" + Img.ErrorCode + "); text saved";
		EndIf;
	EndIf;
	Return R;
EndFunction

Function MemeFactory(Topic, TopText, BottomText, LanguageMode = "Auto") Export
	T = CleanInput(Topic, 1000);
	Top = SingleLine(TopText, 90);
	Bottom = SingleLine(BottomText, 90);
	If IsBlankString(T) And IsBlankString(Top) And IsBlankString(Bottom) Then
		Return Fail("EmptyTopic", "Укажите тему мема или верхнюю/нижнюю подпись.");
	EndIf;
	If IsBlankString(T) Then T = Top; EndIf;
	Lang = DetectLanguage(T);
	If LanguageMode = "Russian" Then Lang = "Russian"; ElsIf LanguageMode = "Ukrainian" Then Lang = "Ukrainian"; EndIf;
	Seed = SeedFor(T + Top + Bottom);
	TopVariants = New Array;
	If Lang = "Ukrainian" Then
		TopVariants.Add("КОЛИ КРЕАТИВ УВІМКНУВСЯ");
		TopVariants.Add("Я ПРОСИВ ОДИН МЕМ");
		TopVariants.Add("VERITY ДИВИТЬСЯ НА ІДЕЮ");
		BottomVariants = New Array;
		BottomVariants.Add("А ВИЙШОВ ЦІЛИЙ КОНТЕНТ-ПЛАН");
		BottomVariants.Add("ТЕПЕР ЗАЛИШИЛОСЯ НАТИСНУТИ «ОПУБЛІКУВАТИ» ВРУЧНУ");
		BottomVariants.Add("І ЦЕ НАВІТЬ БЕЗ ГОСТРИХ КЛИКІВ");
	ElsIf Lang = "Russian" Then
		TopVariants.Add("КОГДА КРЕАТИВ ВНЕЗАПНО ВКЛЮЧИЛСЯ");
		TopVariants.Add("Я ПРОСИЛ ОДИН МЕМ");
		TopVariants.Add("VERITY СМОТРИТ НА ИДЕЮ");
		BottomVariants = New Array;
		BottomVariants.Add("А ПОЛУЧИЛСЯ ЦЕЛЫЙ КОНТЕНТ-ПЛАН");
		BottomVariants.Add("ТЕПЕРЬ ОСТАЛОСЬ НАЖАТЬ «ОПУБЛИКОВАТЬ» ВРУЧНУЮ");
		BottomVariants.Add("И ЭТО ДАЖЕ БЕЗ ОСТРЫХ КЛЫКОВ");
	Else
		TopVariants.Add("WHEN THE CREATIVE BRAIN SUDDENLY WAKES UP");
		TopVariants.Add("I ASKED FOR ONE MEME");
		TopVariants.Add("VERITY LOOKS AT THE IDEA");
		BottomVariants = New Array;
		BottomVariants.Add("AND GOT A WHOLE CONTENT PLAN");
		BottomVariants.Add("NOW JUST PUBLISH IT MANUALLY");
		BottomVariants.Add("NO SHARP FANGS REQUIRED");
	EndIf;
	If IsBlankString(Top) Then Top = PickVariant(Seed, TopVariants); EndIf;
	If IsBlankString(Bottom) Then Bottom = PickVariant(Seed + 1, BottomVariants); EndIf;
	Body = "MEME PACK" + Chars.LF
		+ "Topic: " + T + Chars.LF
		+ "Top text: " + Top + Chars.LF
		+ "Bottom text: " + Bottom + Chars.LF
		+ "Meme concept: friendly yellow spherical Verity mascot, expressive face, clean bright background, large readable caption areas (compose text locally in any image editor)." + Chars.LF
		+ "Image prompt: friendly yellow spherical AI companion reacting to '" + T + "', humorous clean meme template, bright, no scary features" + Chars.LF
		+ "Publishing: manual only; VERITY does not auto-publish to social networks." + Chars.LF
		+ Hashtags(T);
	Rec = VerityContentStudioCore.NewRecord();
	Rec.Type = "Meme";
	Rec.Title = "Meme: " + VerityContentStudioCore.TitleFromText(T, "Idea");
	Rec.Prompt = T;
	Rec.Provider = "LocalCreativeEngine";
	Rec.Model = "verity-meme-v1";
	Rec.Parameters = "top=" + Top + ";bottom=" + Bottom + ";language=" + Lang;
	Rec.Category = "Meme";
	Rec.Tags = "meme, " + Lang;
	Rec.Body = Body;
	Rec.GeneratedBy = "Local";
	Rec = VerityContentStudioCore.CreateRecord(Rec);
	R = NewResult();
	R.Success = True;
	R.ContentId = Rec.Id;
	R.Title = Rec.Title;
	R.Output = Body;
	R.StatusText = "Meme готов: " + Rec.Id + " (текст + промпт; публикация только вручную)";
	R.Classification = "REAL-LOCAL";
	R.BatchCount = 1;
	R.Records.Add(Rec);
	Return R;
EndFunction

Function SocialVariants(Lang, Platform, Topic, Tone, idx)
	V = New Array;
	If Lang = "Ukrainian" Then
		V.Add("Допис для " + Platform + ": «" + Topic + "» — дивимося під кутом «" + Tone + "». Почніть із запитання, додайте 2 факти і м'який заклик до обговорення.");
		V.Add("Коротка ідея для " + Platform + ": 3 причини, чому тема «" + Topic + "» варта уваги. Тон: " + Tone + ". Без автоматичної публікації.");
		V.Add("Карусель для " + Platform + ": слайд 1 — інтрига про «" + Topic + "», слайд 2-4 — прості кроки, слайд 5 — запитання аудиторії.");
		V.Add("Сторіс для " + Platform + ": опитування «Що ви оберете?» на тему «" + Topic + "», потім короткий висновок у стилі " + Tone + ".");
		V.Add("Легкий допис для " + Platform + ": один несподіваний факт про «" + Topic + "», одна дружня порада і хештеги.");
		V.Add("Експертний допис для " + Platform + ": міф проти факту про «" + Topic + "». Тон " + Tone + ", наприкінці — запрошення поставити запитання.");
	ElsIf Lang = "Russian" Then
		V.Add("Пост для " + Platform + ": «" + Topic + "» — смотрим под углом «" + Tone + "». Начните с вопроса, добавьте 2 факта и мягкий призыв к обсуждению.");
		V.Add("Короткая идея для " + Platform + ": 3 причины, почему тема «" + Topic + "» заслуживает внимания. Тон: " + Tone + ". Без автопубликации.");
		V.Add("Карусель для " + Platform + ": слайд 1 — интрига про «" + Topic + "», слайды 2-4 — простые шаги, слайд 5 — вопрос аудитории.");
		V.Add("Сторис для " + Platform + ": опрос «Что выберете?» на тему «" + Topic + "», затем короткий вывод в стиле " + Tone + ".");
		V.Add("Лёгкий пост для " + Platform + ": один неожиданный факт про «" + Topic + "», один дружеский совет и хештеги.");
		V.Add("Экспертный пост для " + Platform + ": миф против факта про «" + Topic + "». Тон " + Tone + ", в конце — приглашение задать вопрос.");
	Else
		V.Add("Post for " + Platform + ": '" + Topic + "' through a " + Tone + " lens. Open with a question, add two facts and a soft discussion prompt.");
		V.Add("Short idea for " + Platform + ": three reasons why '" + Topic + "' matters. Tone: " + Tone + ". Manual publishing only.");
		V.Add("Carousel for " + Platform + ": slide 1 teases '" + Topic + "', slides 2-4 give simple steps, slide 5 asks the audience a question.");
		V.Add("Story for " + Platform + ": poll 'Which one would you pick?' about '" + Topic + "', followed by a short " + Tone + " takeaway.");
		V.Add("Light post for " + Platform + ": one unexpected fact about '" + Topic + "', one friendly tip and hashtags.");
		V.Add("Expert post for " + Platform + ": myth vs fact about '" + Topic + "'. Tone " + Tone + ", end with a question.");
	EndIf;
	Picked = PickVariant(idx, V);
	Return Picked;
EndFunction

Function SocialMediaFactory(Platform, Topic, Tone, Count, LanguageMode = "Auto") Export
	P = CleanInput(Platform, 60);
	If IsBlankString(P) Then P = "Telegram"; EndIf;
	T = CleanInput(Topic, 2000);
	If IsBlankString(T) Then
		Return Fail("EmptyTopic", "Укажите тему для социальных постов.");
	EndIf;
	Tn = SingleLine(Tone, 60);
	If IsBlankString(Tn) Then Tn = "friendly"; EndIf;
	Settings = VerityContentStudioCore.LoadSettings();
	ReqCount = 1;
	If Not IsBlankString(TrimAll(Count)) Then
		Try
			ReqCount = Number(TrimAll(Count));
		Except
			Return Fail("InvalidBatchCount", "Количество постов должно быть числом.");
		EndTry;
	EndIf;
	If ReqCount < 1 Then
		Return Fail("InvalidBatchCount", "Количество постов должно быть не меньше 1.");
	EndIf;
	If ReqCount > Settings.MaxBatch Then
		Return Fail("BatchLimitExceeded", "Запрошено " + String(ReqCount) + ", лимит пакета: " + String(Settings.MaxBatch) + ".");
	EndIf;
	Lang = DetectLanguage(T);
	If LanguageMode = "Russian" Then Lang = "Russian"; ElsIf LanguageMode = "Ukrainian" Then Lang = "Ukrainian"; EndIf;
	Seed = SeedFor(T);
	R = NewResult();
	All = "";
	i = 1;
	While i <= ReqCount Do
		Text = SocialVariants(Lang, P, T, Tn, i - 1);
		Body = Text + Chars.LF + Chars.LF + "Platform: " + P + " | Tone: " + Tn + Chars.LF
			+ "Visual idea: friendly yellow spherical Verity mascot illustrating " + SingleLine(T, 100) + Chars.LF
			+ "Publishing: manual only. VERITY does not connect to or publish on social networks." + Chars.LF
			+ Hashtags(T + " " + P);
		Rec = VerityContentStudioCore.NewRecord();
		Rec.Type = "SocialPost";
		Rec.Title = P + " #" + String(i) + ": " + VerityContentStudioCore.TitleFromText(T, "Post");
		Rec.Prompt = T;
		Rec.Provider = "LocalCreativeEngine";
		Rec.Model = "verity-social-v1";
		Rec.Parameters = "platform=" + P + ";tone=" + Tn + ";variant=" + String(i) + ";language=" + Lang;
		Rec.Category = "Social";
		Rec.Tags = "social, " + P + ", " + Tn;
		Rec.Body = Body;
		Rec.GeneratedBy = "Local";
		Rec = VerityContentStudioCore.CreateRecord(Rec);
		R.Records.Add(Rec);
		If i > 1 Then All = All + Chars.LF + "-----" + Chars.LF; EndIf;
		All = All + "[" + Rec.Id + "] " + Body;
		i = i + 1;
	EndDo;
	R.Success = True;
	R.BatchCount = ReqCount;
	R.Output = All;
	R.ContentId = R.Records[0].Id;
	R.Title = P + ": пакет из " + String(ReqCount) + " постов";
	R.StatusText = "Готово " + String(ReqCount) + " пост(ов) для " + P + ". Публикация только вручную.";
	R.Classification = "REAL-LOCAL";
	Return R;
EndFunction

Function CharacterStudio(CharacterName, Traits, Setting, LanguageMode = "Auto") Export
	N = SingleLine(CharacterName, 80);
	If IsBlankString(N) Then
		Return Fail("EmptyCharacterName", "Укажите имя персонажа.");
	EndIf;
	Tr = CleanInput(Traits, 1000);
	St = CleanInput(Setting, 1000);
	If IsBlankString(Tr) Then Tr = "friendly, curious, funny"; EndIf;
	If IsBlankString(St) Then St = "creative studio"; EndIf;
	Lang = DetectLanguage(Tr + " " + St);
	If LanguageMode = "Russian" Then Lang = "Russian"; ElsIf LanguageMode = "Ukrainian" Then Lang = "Ukrainian"; EndIf;
	Body = "CHARACTER PROFILE" + Chars.LF
		+ "Имя / Ім'я / Name: " + N + Chars.LF
		+ "Черты: " + Tr + Chars.LF
		+ "Мир: " + St + Chars.LF + Chars.LF
		+ "Кто это: " + N + " — дружелюбный персонаж с характером «" + Tr + "». Любит помогать, задаёт точные вопросы и не боится лёгкого юмора." + Chars.LF
		+ "Речь: короткие живые реплики, одно тёплое обращение, без агрессии." + Chars.LF
		+ "Фразы: «Давай придумаем вместе!», «О, это интересный поворот!», «Сохраним идею и попробуем ещё раз»." + Chars.LF
		+ "Правила: помогает, не стыдит, не публикует контент без разрешения." + Chars.LF
		+ "Image prompt: original friendly character " + N + ", " + Tr + ", setting " + St + ", expressive yellow spherical companion style, safe for work, no scary features" + Chars.LF
		+ "Language hint: " + Lang;
	Rec = VerityContentStudioCore.NewRecord();
	Rec.Type = "Character";
	Rec.Title = "Character: " + N;
	Rec.Prompt = "Character " + N + "; traits: " + Tr + "; setting: " + St;
	Rec.Provider = "LocalCreativeEngine";
	Rec.Model = "verity-character-v1";
	Rec.Parameters = "name=" + N + ";language=" + Lang;
	Rec.Category = "Character";
	Rec.Tags = "character, " + Lang;
	Rec.Body = Body;
	Rec.GeneratedBy = "Local";
	Rec = VerityContentStudioCore.CreateRecord(Rec);
	R = NewResult();
	R.Success = True;
	R.ContentId = Rec.Id;
	R.Title = Rec.Title;
	R.Output = Body;
	R.StatusText = "Персонаж создан: " + N + " (" + Rec.Id + ")";
	R.Classification = "REAL-LOCAL";
	R.BatchCount = 1;
	R.Records.Add(Rec);
	Return R;
EndFunction

Function StoryGenerator(Genre, Hero, Premise, Length, LanguageMode = "Auto") Export
	H = SingleLine(Hero, 80);
	Pr = CleanInput(Premise, 1200);
	If IsBlankString(H) Then H = "Веріті"; EndIf;
	If IsBlankString(Pr) Then
		Return Fail("EmptyPremise", "Укажите завязку или идею истории.");
	EndIf;
	G = SingleLine(Genre, 60);
	If IsBlankString(G) Then G = "adventure"; EndIf;
	Ln = Lower(SingleLine(Length, 20));
	If Ln <> "short" And Ln <> "medium" And Ln <> "long" Then Ln = "medium"; EndIf;
	Lang = DetectLanguage(Pr + " " + G + " " + H);
	If LanguageMode = "Russian" Then Lang = "Russian"; ElsIf LanguageMode = "Ukrainian" Then Lang = "Ukrainian"; EndIf;
	Body = "";
	If Lang = "Ukrainian" Then
		Body = "Історія: «" + Pr + "»" + Chars.LF + "Жанр: " + G + " | Герой: " + H + Chars.LF + Chars.LF
			+ H + " прокинувся в майстерні, де пахло свіжою кавою та ідеями. «" + Pr + "» — прошепотіла записка на столі." + Chars.LF + Chars.LF
			+ "Спершу здавалося, що все просто. Але кожна спроба додати яскравий штрих відкривала новий поворот: старі кнопки оживали, а нотатки самі складалися у план." + Chars.LF + Chars.LF
			+ H + " усміхнувся і вирішив не поспішати. Він вибрав одну маленьку дію, перевірив її та зробив наступний крок." + Chars.LF;
		If Ln <> "short" Then
			Body = Body + Chars.LF + "Коли надворі почало світати, герой зрозумів: найкраща історія — та, яку хочеться розповісти комусь іншому. Він зберіг чернетку і написав перше речення вголос." + Chars.LF;
		EndIf;
		If Ln = "long" Then
			Body = Body + Chars.LF + "А наступного ранку майстерня зустріла його новими ідеями. Історія не закінчилася — вона просто взяла паузу, щоб повернутися ще теплішою." + Chars.LF;
		EndIf;
		Body = Body + Chars.LF + "Мораль: творчість любить маленькі кроки та добрий гумор.";
	ElsIf Lang = "Russian" Then
		Body = "История: «" + Pr + "»" + Chars.LF + "Жанр: " + G + " | Герой: " + H + Chars.LF + Chars.LF
			+ H + " проснулся в мастерской, где пахло свежим кофе и идеями. «" + Pr + "» — прошептала записка на столе." + Chars.LF + Chars.LF
			+ "Сначала всё казалось простым. Но каждая попытка добавить яркий штрих открывала новый поворот: старые кнопки оживали, а заметки сами складывались в план." + Chars.LF + Chars.LF
			+ H + " улыбнулся и решил не спешить. Он выбрал одно маленькое действие, проверил его и сделал следующий шаг." + Chars.LF;
		If Ln <> "short" Then
			Body = Body + Chars.LF + "Когда за окном начало светать, герой понял: лучшая история — та, которую хочется рассказать кому-то ещё. Он сохранил черновик и произнёс первое предложение вслух." + Chars.LF;
		EndIf;
		If Ln = "long" Then
			Body = Body + Chars.LF + "А на следующее утро мастерская встретила его новыми идеями. История не закончилась — она просто взяла паузу, чтобы вернуться ещё теплее." + Chars.LF;
		EndIf;
		Body = Body + Chars.LF + "Мораль: творчество любит маленькие шаги и добрый юмор.";
	Else
		Body = "Story: '" + Pr + "'" + Chars.LF + "Genre: " + G + " | Hero: " + H + Chars.LF + Chars.LF
			+ H + " woke up in a studio that smelled of fresh coffee and ideas. '" + Pr + "' whispered a note on the desk." + Chars.LF + Chars.LF
			+ "At first everything looked simple. Yet every bright touch opened a new turn: old buttons came alive and notes arranged themselves into a plan." + Chars.LF + Chars.LF
			+ H + " smiled and decided not to rush. The hero picked one small action, checked it and took the next step." + Chars.LF;
		If Ln <> "short" Then
			Body = Body + Chars.LF + "As dawn touched the window, the hero understood: the best story is the one you want to tell someone else. The draft was saved and the first sentence spoken aloud." + Chars.LF;
		EndIf;
		If Ln = "long" Then
			Body = Body + Chars.LF + "Next morning the studio greeted the hero with new ideas. The story did not end - it took a short pause to return even warmer." + Chars.LF;
		EndIf;
		Body = Body + Chars.LF + "Moral: creativity loves small steps and kind humour.";
	EndIf;
	Rec = VerityContentStudioCore.NewRecord();
	Rec.Type = "Story";
	Rec.Title = "Story (" + G + "): " + VerityContentStudioCore.TitleFromText(Pr, "Story");
	Rec.Prompt = Pr;
	Rec.Provider = "LocalCreativeEngine";
	Rec.Model = "verity-story-v1";
	Rec.Parameters = "genre=" + G + ";hero=" + H + ";length=" + Ln + ";language=" + Lang;
	Rec.Category = "Story";
	Rec.Tags = "story, " + G + ", " + Lang;
	Rec.Body = Body;
	Rec.GeneratedBy = "Local";
	Rec = VerityContentStudioCore.CreateRecord(Rec);
	R = NewResult();
	R.Success = True;
	R.ContentId = Rec.Id;
	R.Title = Rec.Title;
	R.Output = Body;
	R.StatusText = "История готова: " + Rec.Id + " (" + Ln + ")";
	R.Classification = "REAL-LOCAL";
	R.BatchCount = 1;
	R.Records.Add(Rec);
	Return R;
EndFunction

Function SaveImageFailure(Prompt, Provider, Model, Size, ProviderResult)
	FailRec = VerityContentStudioCore.NewRecord();
	FailRec.Type = "Image";
	FailRec.Title = "Image (failed): " + VerityContentStudioCore.TitleFromText(Prompt, "Prompt");
	FailRec.Prompt = Prompt;
	FailRec.Provider = Provider;
	FailRec.Model = Model;
	FailRec.Parameters = "size=" + Size + ";attempts=" + String(ProviderResult.Attempts) + ";classification=" + ProviderResult.Classification;
	FailRec.Category = "Image";
	FailRec.Tags = "image, failed, " + Provider;
	FailRec.Status = "Failed";
	FailRec.ErrorCode = ProviderResult.ErrorCode;
	FailRec.ErrorDetail = ProviderResult.ErrorDetail;
	FailRec.GeneratedBy = "Provider";
	FailRec.Body = "Image generation did not succeed. Code: " + ProviderResult.ErrorCode + ". " + ProviderResult.ErrorDetail;
	FailRec = VerityContentStudioCore.CreateRecord(FailRec);
	Return FailRec;
EndFunction

Function GenerateImageContent(Prompt, ProviderCode, ModelCode, SizeCode, TimeoutOverride = 0, CostLimitOverride = 0, ConfirmPaid = True, AllowDuplicate = False) Export
	PromptText = CleanInput(Prompt, 4000);
	If IsBlankString(PromptText) Then
		Return Fail("EmptyPrompt", "Введите промпт для генерации изображения.");
	EndIf;
	Settings = VerityContentStudioCore.LoadSettings();
	RawProvider = "";
	If TypeOf(ProviderCode) = Type("String") Then
		RawProvider = TrimAll(ProviderCode);
	EndIf;
	P = VerityContentStudioCore.NormalizeProvider(RawProvider);
	If IsBlankString(RawProvider) Then
		P = Settings.ImageProvider;
	ElsIf IsBlankString(P) Then
		R = NewResult();
		R.ErrorCode = "UnsupportedProvider";
		R.Error = "Провайдер не поддерживается: " + RawProvider + ". Доступны OpenAI и Mock.";
		R.StatusText = R.ErrorCode + ": " + R.Error;
		Return R;
	EndIf;
	If IsBlankString(P) Then
		Return Fail("UnsupportedProvider", "Провайдер не поддерживается.");
	EndIf;
	M = VerityContentStudioCore.NormalizeModel(P, ModelCode);
	If IsBlankString(M) Then M = Settings.ImageModel; EndIf;
	S = VerityContentStudioCore.NormalizeSize(P, M, SizeCode);
	If IsBlankString(S) Then S = Settings.ImageSize; EndIf;
	Timeout = Settings.TimeoutSeconds;
	If TypeOf(TimeoutOverride) = Type("Number") And TimeoutOverride > 0 Then
		Timeout = TimeoutOverride;
	EndIf;
	If Timeout < 5 Then Timeout = 5; EndIf;
	If Timeout > 180 Then Timeout = 180; EndIf;
	CostLimit = Settings.CostLimitUnits;
	If TypeOf(CostLimitOverride) = Type("Number") And CostLimitOverride > 0 Then
		CostLimit = CostLimitOverride;
	EndIf;
	Quality = VerityImageProviderServer.NormalizeQuality(M, Settings.ImageQuality);
	Style = VerityImageProviderServer.NormalizeStyle(M, Settings.ImageStyle);
	RequestHash = VerityContentStudioCore.RequestFingerprint(P, M, PromptText, S, Quality + "|" + Style);
	If P = "OpenAI" And Not ConfirmPaid Then
		R = NewResult();
		R.ErrorCode = "ConfirmationRequired";
		R.Provider = P;
		R.Error = "Explicit confirmation is required before sending a paid provider request; cost estimate is not exposed by the API.";
		R.StatusText = R.ErrorCode + ": " + R.Error;
		Return R;
	EndIf;
	If Not AllowDuplicate Then
		ExistingIds = VerityContentStudioCore.ListIds();
		idx = 0;
		While idx < ExistingIds.Count() Do
			Candidate = VerityContentStudioCore.LoadRecord(ExistingIds[idx]);
			If Candidate.Type = "Image" And Candidate.Status = "Ready" And Candidate.RequestHash = RequestHash And VerityContentStudioCore.AssetExists(Candidate) Then
				R = NewResult();
				R.ErrorCode = "DuplicateRequest";
				R.ContentId = Candidate.Id;
				R.Title = Candidate.Title;
				R.Provider = Candidate.Provider;
				R.Error = "Identical image request already completed; existing asset reused without a new paid request. Use AllowDuplicate to force regeneration.";
				R.StatusText = R.ErrorCode + ": " + Candidate.Id;
				R.PreviewPath = VerityContentStudioCore.AssetFullPath(Candidate.AssetPath);
				Return R;
			EndIf;
			idx = idx + 1;
		EndDo;
	EndIf;

	If CostLimit < 1 Then
		Return Fail("CostLimitExceeded", "Лимит стоимости не позволяет выполнить генерацию.");
	EndIf;

	If Settings.CancelRequested Then
		VerityContentStudioCore.SetCancelRequested(False);
		R = NewResult();
		R.ErrorCode = "Cancelled";
		R.Error = "Генерация отменена до отправки запроса.";
		R.StatusText = "Cancelled: генерация отменена.";
		R.Provider = P;
		Return R;
	EndIf;

	Req = New Structure;
	Req.Insert("Provider", P);
	Req.Insert("Model", M);
	Req.Insert("Prompt", PromptText);
	Req.Insert("Size", S);
	Req.Insert("TimeoutSeconds", Timeout);
	Req.Insert("MaxAttempts", Settings.MaxAttempts);
	Req.Insert("Quality", Quality);
	Req.Insert("Style", Style);
	Resp = VerityImageProviderServer.Generate(Req);
	VerityContentStudioCore.SetCancelRequested(False);

	R = NewResult();
	R.Classification = Resp.Classification;
	R.IsMock = Resp.IsMock;
	R.Provider = Resp.Provider;
	If Not Resp.Success Then
		Failed = SaveImageFailure(PromptText, P, M, S, Resp);
		R.Provider = P;
		R.ErrorCode = Resp.ErrorCode;
		R.Error = Resp.ErrorDetail;
		R.ContentId = Failed.Id;
		R.Title = Failed.Title;
		R.Output = Failed.Body;
		R.StatusText = Resp.ErrorCode + ": " + Resp.ErrorDetail;
		R.UsageUnits = 0;
		R.Records.Add(Failed);
		Return R;
	EndIf;

	ImageRec = VerityContentStudioCore.NewRecord();
	ImageRec.Type = "Image";
	ImageRec.Title = "Image: " + VerityContentStudioCore.TitleFromText(PromptText, "Generated");
	ImageRec.Prompt = PromptText;
	ImageRec.Provider = Resp.Provider;
	ImageRec.Model = Resp.Model;
	ImageRec.Parameters = "size=" + S + ";width=" + String(Resp.Width) + ";height=" + String(Resp.Height) + ";quality=" + Quality + ";style=" + Style + ";attempts=" + String(Resp.Attempts) + ";classification=" + Resp.Classification;
	ImageRec.Category = "Image";
	ImageRec.Tags = "image, " + Resp.Provider + ", " + S;
	ImageRec.Status = "Ready";
	ImageRec.UsageUnits = Resp.UsageUnits;
	ImageRec.GeneratedBy = Resp.Provider;
	If Resp.IsMock Then
		ImageRec.Body = "MOCK ONLY image from deterministic test provider " + Resp.Model + "." + Chars.LF
			+ "Prompt: " + PromptText + Chars.LF + "Size: " + S + Chars.LF
			+ "This asset verifies workflow wiring and is not real AI image generation.";
	Else
		ImageRec.Body = "Image generated by " + Resp.Provider + " / " + Resp.Model + "." + Chars.LF
			+ "Prompt: " + PromptText + Chars.LF + "Size: " + S;
	EndIf;
	ImageRec = VerityContentStudioCore.CreateRecord(ImageRec);
	Asset = VerityContentStudioCore.SaveAssetBytes(ImageRec.Id, Resp.Format, Resp.ImageBase64);
	If Not Asset.Ok Then
		ImageRec.Status = "Failed";
		ImageRec.ErrorCode = "AssetWriteFailed";
		ImageRec.ErrorDetail = "Generated image could not be stored: " + Asset.Error;
		ImageRec.Body = "Image was generated but asset storage failed. Code: AssetWriteFailed.";
		VerityContentStudioCore.UpdateRecord(ImageRec);
		R.ErrorCode = "AssetWriteFailed";
		R.Error = ImageRec.ErrorDetail;
		R.ContentId = ImageRec.Id;
		R.Title = ImageRec.Title;
		R.Output = ImageRec.Body;
		R.StatusText = "AssetWriteFailed: " + ImageRec.ErrorDetail;
		R.Records.Add(ImageRec);
		Return R;
	EndIf;
	ImageRec.AssetPath = Asset.RelativePath;
	ImageRec.AssetMime = Resp.Mime;
	ImageRec.AssetBytes = Asset.Bytes;
	ImageRec.AssetHash = Asset.Hash;
	ImageRec.RequestHash = RequestHash;
	VerityContentStudioCore.UpdateRecord(ImageRec);
	VerityContentStudioCore.TouchGenerated();
	R.Success = True;
	R.ContentId = ImageRec.Id;
	R.Width = Resp.Width;
	R.Height = Resp.Height;
	R.Title = ImageRec.Title;
	R.Output = ImageRec.Body;
	R.PreviewPath = Asset.FullPath;
	R.Records.Add(ImageRec);
	R.UsageUnits = Resp.UsageUnits;
	If Resp.IsMock Then
		R.StatusText = "MOCK ONLY: тестовое изображение сохранено (" + ImageRec.Id + "). Это не реальная AI-генерация.";
	Else
		R.StatusText = "REAL: изображение сохранено (" + ImageRec.Id + "). Провайдер " + Resp.Provider + " / " + Resp.Model + ".";
	EndIf;
	Return R;
EndFunction

Function Regenerate(Id, Mode = "") Export
	If Not VerityContentStudioCore.ValidId(Id) Then
		Return Fail("InvalidContentId", "Контент не найден.");
	EndIf;
	If Not VerityContentStudioCore.RecordExists(Id) Then
		Return Fail("ContentNotFound", "Контент не найден в библиотеке.");
	EndIf;
	Rec = VerityContentStudioCore.LoadRecord(Id);
	If Rec.Type = "Image" Then
		Provider = Rec.Provider;
		If Provider = "OpenAI" Or Provider = "Mock" Then
			// keep provider
		Else
			Provider = "";
		EndIf;
		Return GenerateImageContent(Rec.Prompt, Provider, Rec.Model, "", 0, 0, True, True);
	ElsIf Rec.Type = "Meme" Then
		Return MemeFactory(Rec.Prompt, "", "", "Auto");
	ElsIf Rec.Type = "SocialPost" Then
		Platform = "Telegram";
		Tone = "friendly";
		If Find(Rec.Parameters, "platform=") > 0 Then
			Platform = ExtractParam(Rec.Parameters, "platform=");
		EndIf;
		If Find(Rec.Parameters, "tone=") > 0 Then
			Tone = ExtractParam(Rec.Parameters, "tone=");
		EndIf;
		Return SocialMediaFactory(Platform, Rec.Prompt, Tone, "1", "Auto");
	ElsIf Rec.Type = "Character" Then
		N = ExtractParam(Rec.Parameters, "name=");
		If IsBlankString(N) Then N = VerityContentStudioCore.TitleFromText(Rec.Title, "Character"); EndIf;
		Return CharacterStudio(N, Rec.Prompt, Rec.Body, "Auto");
	ElsIf Rec.Type = "Story" Then
		G = ExtractParam(Rec.Parameters, "genre=");
		H = ExtractParam(Rec.Parameters, "hero=");
		L = ExtractParam(Rec.Parameters, "length=");
		Return StoryGenerator(G, H, Rec.Prompt, L, "Auto");
	EndIf;
	Variation = 0;
	VarRaw = ExtractParam(Rec.Parameters, "variation=");
	If Not IsBlankString(VarRaw) Then
		Try
			Variation = Number(VarRaw);
		Except
			Variation = 0;
		EndTry;
	EndIf;
	If Upper(SingleLine(Mode, 20)) = "VARIATION" Or Upper(SingleLine(Mode, 20)) = "PACK" Then
		Variation = Variation + 1;
		Return QuickSlopStudio(Rec.Prompt, ExtractParam(Rec.Parameters, "format="), "Auto", True, Variation);
	EndIf;
	Return QuickSlop(Rec.Prompt, ExtractParam(Rec.Parameters, "format="), "Auto", Variation);
EndFunction

Function ExtractParam(Text, Prefix)
	If TypeOf(Text) <> Type("String") Then Return ""; EndIf;
	Pos = Find(Text, Prefix);
	If Pos <= 0 Then Return ""; EndIf;
	Rest = Mid(Text, Pos + StrLen(Prefix));
	Semi = Find(Rest, ";");
	If Semi > 0 Then
		Rest = Left(Rest, Semi - 1);
	EndIf;
	Return TrimAll(Rest);
EndFunction

Function FormatRecordText(Rec) Export
	If TypeOf(Rec) <> Type("Structure") Then
		Return "";
	EndIf;
	Fav = "no";
	If Rec.IsFavorite Then Fav = "yes"; EndIf;
	Text = "ID: " + Rec.Id + Chars.LF
		+ "Title: " + Rec.Title + Chars.LF
		+ "Type: " + Rec.Type + " | Category: " + Rec.Category + " | Status: " + Rec.Status + Chars.LF
		+ "Provider: " + Rec.Provider + " / " + Rec.Model + Chars.LF
		+ "Parameters: " + Rec.Parameters + Chars.LF
		+ "Created: " + Rec.Created + " | Updated: " + Rec.Updated + Chars.LF
		+ "Favorite: " + Fav + " | Tags: " + Rec.Tags + " | Pack: " + Rec.PackId + Chars.LF
		+ "Prompt: " + Rec.Prompt + Chars.LF;
	If Not IsBlankString(Rec.AssetPath) Then
		Text = Text + "Asset: " + Rec.AssetPath + " (" + Rec.AssetMime + ", " + String(Rec.AssetBytes) + " bytes, sha256=" + Rec.AssetHash + ")" + Chars.LF;
	EndIf;
	If Not IsBlankString(Rec.ErrorCode) Then
		Text = Text + "Error: " + Rec.ErrorCode + " - " + Rec.ErrorDetail + Chars.LF;
	EndIf;
	Text = Text + Chars.LF + Rec.Body;
	Return Text;
EndFunction

Function ListText(Query, Category, FavoritesOnly) Export
	Records = VerityContentStudioCore.SearchRecords(Query, Category, FavoritesOnly);
	Text = "";
	idx = 0;
	While idx < Records.Count() Do
		R = Records[idx];
		Num = idx + 1;
		Fav = " ";
		If R.IsFavorite Then Fav = "*"; EndIf;
		StatusMark = "OK";
		If R.Status <> "Ready" Then StatusMark = R.Status; EndIf;
		If idx > 0 Then Text = Text + Chars.LF; EndIf;
		Text = Text + "[" + String(Num) + "] " + Fav + " " + R.Id + " | " + R.Type + " | " + R.Category + " | " + StatusMark + " | " + R.Title;
		idx = idx + 1;
	EndDo;
	If IsBlankString(Text) Then
		Text = "(Контента пока нет. Создайте первый Quick Slop или изображение.)";
	EndIf;
	Return Text;
EndFunction

Function GetLibraryRecordByNumber(Number)
	Records = VerityContentStudioCore.SearchRecords("", "", False);
	If TypeOf(Number) <> Type("Number") Then
		Return Undefined;
	EndIf;
	If Number < 1 Or Number > Records.Count() Then
		Return Undefined;
	EndIf;
	Return Records[Number - 1];
EndFunction

Function RecordIdByNumber(Number, Query, Category, FavoritesOnly) Export
	If TypeOf(Number) <> Type("Number") Then
		Return "";
	EndIf;
	Records = VerityContentStudioCore.SearchRecords(Query, Category, FavoritesOnly);
	If Number < 1 Or Number > Records.Count() Then
		Return "";
	EndIf;
	Return Records[Number - 1].Id;
EndFunction

Function PreviewByNumber(Number) Export
	Rec = GetLibraryRecordByNumber(Number);
	If Rec = Undefined Then
		Return Fail("InvalidSelection", "Выберите номер записи из списка библиотеки.");
	EndIf;
	R = NewResult();
	R.Success = True;
	R.ContentId = Rec.Id;
	R.Title = Rec.Title;
	R.Output = FormatRecordText(Rec);
	R.PreviewPath = VerityContentStudioCore.AssetFullPath(Rec.AssetPath);
	R.StatusText = "Предпросмотр: " + Rec.Id;
	R.Records.Add(Rec);
	Return R;
EndFunction

Function PreviewById(Id) Export
	If Not VerityContentStudioCore.ValidId(Id) Then
		Return Fail("InvalidContentId", "Контент не найден.");
	EndIf;
	If Not VerityContentStudioCore.RecordExists(Id) Then
		Return Fail("ContentNotFound", "Контент не найден в библиотеке.");
	EndIf;
	Rec = VerityContentStudioCore.LoadRecord(Id);
	R = NewResult();
	R.Success = True;
	R.ContentId = Rec.Id;
	R.Title = Rec.Title;
	R.Output = FormatRecordText(Rec);
	R.PreviewPath = VerityContentStudioCore.AssetFullPath(Rec.AssetPath);
	R.StatusText = "Предпросмотр: " + Rec.Id;
	R.Records.Add(Rec);
	Return R;
EndFunction

Function ToggleFavorite(Id) Export
	If Not VerityContentStudioCore.ValidId(Id) Then
		Return Fail("InvalidContentId", "Контент не найден.");
	EndIf;
	If Not VerityContentStudioCore.RecordExists(Id) Then
		Return Fail("ContentNotFound", "Контент не найден в библиотеке.");
	EndIf;
	Rec = VerityContentStudioCore.LoadRecord(Id);
	Rec.IsFavorite = Not Rec.IsFavorite;
	VerityContentStudioCore.UpdateRecord(Rec);
	R = NewResult();
	R.Success = True;
	R.ContentId = Rec.Id;
	R.Title = Rec.Title;
	If Rec.IsFavorite Then
		R.StatusText = "Добавлено в избранное: " + Rec.Id;
	Else
		R.StatusText = "Убрано из избранного: " + Rec.Id;
	EndIf;
	R.Records.Add(Rec);
	Return R;
EndFunction

Function DeleteContent(Id) Export
	R = NewResult();
	R.ContentId = Id;
	If Not VerityContentStudioCore.ValidId(Id) Then
		R.ErrorCode = "InvalidContentId";
		R.Error = "Контент не найден.";
		R.StatusText = R.ErrorCode + ": " + R.Error;
		Return R;
	EndIf;
	If Not VerityContentStudioCore.RecordExists(Id) Then
		R.ErrorCode = "ContentNotFound";
		R.Error = "Контент не найден в библиотеке.";
		R.StatusText = R.ErrorCode + ": " + R.Error;
		Return R;
	EndIf;
	Del = VerityContentStudioCore.DeleteRecord(Id);
	If Del.Deleted Then
		R.Success = True;
		R.StatusText = "Удалено: " + Id;
		If Del.Error <> "" Then
			R.StatusText = R.StatusText + " (активы очищены частично)";
		EndIf;
	Else
		R.ErrorCode = Del.Error;
		R.Error = "Не удалось удалить контент.";
		R.StatusText = Del.Error + ": не удалось удалить контент.";
	EndIf;
	Return R;
EndFunction

Function DeletePack(Id) Export
	R = NewResult();
	R.ContentId = Id;
	If Not VerityContentStudioCore.ValidId(Id) Or Not VerityContentStudioCore.RecordExists(Id) Then
		R.ErrorCode = "ContentNotFound";
		R.Error = "Content pack root record was not found.";
		R.StatusText = R.ErrorCode + ": " + R.Error;
		Return R;
	EndIf;
	RootRec = VerityContentStudioCore.LoadRecord(Id);
	PackKey = RootRec.PackId;
	If IsBlankString(PackKey) Then PackKey = Id; EndIf;
	Ids = VerityContentStudioCore.ListIds();
	Deleted = 0;
	idx = 0;
	While idx < Ids.Count() Do
		Item = VerityContentStudioCore.LoadRecord(Ids[idx]);
		If Item.Id = PackKey Or Item.PackId = PackKey Then
			Del = VerityContentStudioCore.DeleteRecord(Item.Id);
			If Del.Deleted Then Deleted = Deleted + 1; EndIf;
		EndIf;
		idx = idx + 1;
	EndDo;
	R.Success = True;
	R.PackId = PackKey;
	R.StatusText = "Content pack deleted: " + String(Deleted) + " item(s) for " + PackKey;
	Return R;
EndFunction

Function UniqueBase(Id)
	Stamp = Format(CurrentUniversalDate(), "DF=yyyyMMdd-HHmmss");
	Base = Id + "-" + Stamp;
	Counter = 1;
	Root = VerityContentStudioCore.ExportRoot();
	Exts = New Array;
	Exts.Add(".txt");
	Exts.Add(".md");
	Exts.Add(".json");
	Exts.Add(".zip");
	Exts.Add(".png");
	Exts.Add(".jpg");
	Exts.Add(".jpeg");
	Exts.Add("-image.png");
	Exts.Add("-image.jpg");
	Exts.Add("-image.jpeg");
	While True Do
		Candidate = Base;
		If Counter > 1 Then
			Candidate = Base + "-" + String(Counter);
		EndIf;
		Busy = False;
		ei = 0;
		While ei < Exts.Count() Do
			F = New File(Root + "\" + Candidate + Exts[ei]);
			If F.Exists() Then
				Busy = True;
			EndIf;
			ei = ei + 1;
		EndDo;
		If Not Busy Then
			Return Candidate;
		EndIf;
		Counter = Counter + 1;
	EndDo;
	Return Base;
EndFunction
Function ExportText(Rec, Format, Base)
	If Upper(Format) = "MARKDOWN" Or Upper(Format) = "MD" Then
		Return "# " + Rec.Title + Chars.LF + Chars.LF + FormatRecordText(Rec);
	ElsIf Format = "JSON" Then
		J = New Structure;
		J.Insert("id", Rec.Id);
		J.Insert("title", Rec.Title);
		J.Insert("type", Rec.Type);
		J.Insert("category", Rec.Category);
		J.Insert("status", Rec.Status);
		J.Insert("provider", Rec.Provider);
		J.Insert("model", Rec.Model);
		J.Insert("prompt", Rec.Prompt);
		J.Insert("parameters", Rec.Parameters);
		J.Insert("tags", Rec.Tags);
		J.Insert("favorite", Rec.IsFavorite);
		J.Insert("created", Rec.Created);
		J.Insert("updated", Rec.Updated);
		J.Insert("body", Rec.Body);
		J.Insert("assetPath", Rec.AssetPath);
		J.Insert("assetMime", Rec.AssetMime);
		J.Insert("assetBytes", Rec.AssetBytes);
		J.Insert("assetHash", Rec.AssetHash);
		J.Insert("packId", Rec.PackId);
		J.Insert("requestHash", Rec.RequestHash);
		Return VerityJson.Stringify(J);
	EndIf;
	Return FormatRecordText(Rec);
EndFunction

Function ExportContent(Id, Format) Export
	If Not VerityContentStudioCore.ValidId(Id) Then
		Return Fail("InvalidContentId", "Контент не найден.");
	EndIf;
	If Not VerityContentStudioCore.RecordExists(Id) Then
		Return Fail("ContentNotFound", "Контент не найден в библиотеке.");
	EndIf;
	FmtRaw = Upper(SingleLine(Format, 30));
	If IsBlankString(FmtRaw) Then FmtRaw = "TXT"; EndIf;
	If FmtRaw <> "TXT" And FmtRaw <> "MARKDOWN" And FmtRaw <> "MD" And FmtRaw <> "JSON" And FmtRaw <> "IMAGE" And FmtRaw <> "COMBINED" And FmtRaw <> "ZIP" Then
		Return Fail("UnsupportedExportFormat", "Поддерживаются TXT, Markdown, JSON, Image, Combined и ZIP.");
	EndIf;
	Rec = VerityContentStudioCore.LoadRecord(Id);
	If (FmtRaw = "IMAGE" Or FmtRaw = "COMBINED" Or FmtRaw = "ZIP") And Not VerityContentStudioCore.AssetExists(Rec) Then
		If FmtRaw = "IMAGE" Or FmtRaw = "COMBINED" Or FmtRaw = "ZIP" Then
			Return Fail("NoAsset", "У выбранного контента нет сохранённого изображения.");
		EndIf;
	EndIf;
	Root = VerityContentStudioCore.ExportRoot();
	Base = UniqueBase(Id);
	R = NewResult();
	R.ContentId = Id;
	R.Title = Rec.Title;
	R.Classification = "REAL-LOCAL";
	Try
		If FmtRaw = "IMAGE" Then
			AssetFull = VerityContentStudioCore.AssetFullPath(Rec.AssetPath);
			Ext = "png";
			If Rec.AssetMime = "image/jpeg" Then Ext = "jpg"; EndIf;
			Dest = Root + "\" + Base + "." + Ext;
			Bin = New BinaryData(AssetFull);
			Bin.Write(Dest);
			R.Success = True;
			R.ExportedPath = Dest;
			R.ExportFormat = "IMAGE";
			R.StatusText = "Изображение экспортировано: " + Dest;
		ElsIf FmtRaw = "COMBINED" Or FmtRaw = "ZIP" Then
			AssetFull = VerityContentStudioCore.AssetFullPath(Rec.AssetPath);
			Ext = "png";
			If Rec.AssetMime = "image/jpeg" Then Ext = "jpg"; EndIf;
			ImgDest = Root + "\" + Base + "-image." + Ext;
			Bin = New BinaryData(AssetFull);
			Bin.Write(ImgDest);
			TextDest = Root + "\" + Base + ".md";
			TextContent = "# " + Rec.Title + Chars.LF + Chars.LF + FormatRecordText(Rec) + Chars.LF + Chars.LF
				+ "![Content image](" + Base + "-image." + Ext + ")" + Chars.LF;
			Tb = GetBinaryDataFromString(TextContent, "UTF-8");
			Tb.Write(TextDest);
			R.ExportedPath = TextDest;
			R.ExportFormat = "COMBINED";
			R.StatusText = "Комбинированный пакет (текст + изображение): " + TextDest;
			If FmtRaw = "ZIP" Then
				ZipDest = Root + "\" + Base + ".zip";
				ZW = New ZipFileWriter(ZipDest);
				ZW.Add(TextDest);
				ZW.Add(ImgDest);
				ZW.Write();
				R.ExportedPath = ZipDest;
				R.ExportFormat = "ZIP";
				R.StatusText = "ZIP-пакет (текст + изображение): " + ZipDest;
			EndIf;
			R.Success = True;
		Else
			Content = ExportText(Rec, FmtRaw, Base);
			Ext = ".txt";
			OutFmt = "TXT";
			If FmtRaw = "MARKDOWN" Or FmtRaw = "MD" Then
				Ext = ".md";
				OutFmt = "Markdown";
			ElsIf FmtRaw = "JSON" Then
				Ext = ".json";
				OutFmt = "JSON";
			EndIf;
			Dest = Root + "\" + Base + Ext;
			B = GetBinaryDataFromString(Content, "UTF-8");
			B.Write(Dest);
			R.Success = True;
			R.ExportedPath = Dest;
			R.ExportFormat = OutFmt;
			R.StatusText = "Экспортировано (" + OutFmt + "): " + Dest;
		EndIf;
	Except
		R.Success = False;
		R.ErrorCode = "ExportFailed";
		R.Error = "Не удалось записать экспорт: " + ErrorDescription();
		R.StatusText = "ExportFailed: " + R.Error;
	EndTry;
	Return R;
EndFunction

Function ExportPackZip(Id) Export
	If Not VerityContentStudioCore.ValidId(Id) Or Not VerityContentStudioCore.RecordExists(Id) Then
		Return Fail("ContentNotFound", "Content pack was not found.");
	EndIf;
	RootRec = VerityContentStudioCore.LoadRecord(Id);
	PackKey = RootRec.PackId;
	If IsBlankString(PackKey) Then PackKey = Id; EndIf;
	Items = New Array;
	AllIds = VerityContentStudioCore.ListIds();
	idx = 0;
	While idx < AllIds.Count() Do
		Item = VerityContentStudioCore.LoadRecord(AllIds[idx]);
		If Item.Id = PackKey Or Item.PackId = PackKey Then
			Items.Add(Item);
		EndIf;
		idx = idx + 1;
	EndDo;
	Base = UniqueBase(PackKey);
	Root = VerityContentStudioCore.ExportRoot();
	Dest = Root + "\" + Base + "-pack.zip";
	R = NewResult();
	R.ContentId = Id;
	R.PackId = PackKey;
	Try
		ZW = New ZipFileWriter(Dest);
		Texts = "";
		k = 0;
		While k < Items.Count() Do
			Item = Items[k];
			Texts = Texts + "# " + Item.Title + Chars.LF + Chars.LF + FormatRecordText(Item) + Chars.LF + Chars.LF;
			If VerityContentStudioCore.AssetExists(Item) Then
				ZW.Add(VerityContentStudioCore.AssetFullPath(Item.AssetPath));
			EndIf;
			k = k + 1;
		EndDo;
		TextDest = Root + "\" + Base + "-pack.md";
		B = GetBinaryDataFromString(Texts, "UTF-8");
		B.Write(TextDest);
		ZW.Add(TextDest);
		ZW.Write();
		R.Success = True;
		R.ExportedPath = Dest;
		R.ExportFormat = "ZIP";
		R.StatusText = "ZIP content pack exported: " + Dest;
	Except
		R.ErrorCode = "ExportFailed";
		R.Error = "Content pack export failed: " + ErrorDescription();
		R.StatusText = R.ErrorCode + ": " + R.Error;
	EndTry;
	Return R;
EndFunction

Function LibraryRecordById(Id) Export
	If Not VerityContentStudioCore.ValidId(Id) Then
		Return Undefined;
	EndIf;
	Return VerityContentStudioCore.LoadRecord(Id);
EndFunction

Function ProviderStatus() Export
	Return VerityImageProviderServer.ProviderStatusText();
EndFunction

Function CancelActiveGeneration() Export
	VerityContentStudioCore.SetCancelRequested(True);
	Return "Cancellation requested. It is honoured before the next provider request or batch item.";
EndFunction

Function ResetCancellation() Export
	VerityContentStudioCore.SetCancelRequested(False);
	Return "Cancellation reset.";
EndFunction

#endregion

#region Stage061

// Shared factory orchestration for Stage 061 workspaces.
// All factories reuse Core persistence, provider-neutral image generation,
// pack linking, validation and COM-safe metadata without storing secrets.

Procedure SetPackRoot(Rec) Export
	Rec.PackId = Rec.Id;
	VerityContentStudioCore.UpdateRecord(Rec);
EndProcedure
Function FactoryLanguage(LanguageMode, Text) Export
	L = DetectLanguage(Text);
	If LanguageMode = "Russian" Then
		L = "Russian";
	ElsIf LanguageMode = "Ukrainian" Then
		L = "Ukrainian";
	EndIf;
	Return L;
EndFunction

Function StudioVisualPrompt(Factory, CoreText, Style, VariationSeed) Export
	S = SingleLine(CoreText, 260);
	Angles = New Array;
	Angles.Add("warm studio lighting, soft golden highlights, polished playful composition");
	Angles.Add("bright editorial illustration, clean pastel background, friendly pose");
	Angles.Add("cinematic soft focus, cozy atmospheric glow, crisp detail");
	Angles.Add("clean graphic composition, balanced negative space, expressive character design");
	Seed = SeedFor(Factory + "|" + S + "|" + Style);
	If TypeOf(VariationSeed) = Type("Number") And VariationSeed <> 0 Then
		Seed = Seed + Int(VariationSeed) * 19;
	EndIf;
	Return "original creative illustration for " + Lower(Factory) + " (" + SingleLine(Style, 40) + "): " + S
		+ ", " + PickVariant(Seed, Angles)
		+ ", clean composition, no text artifacts, no fangs, no claws, no horror";
EndFunction

Function FinalizeFactoryPack(PackRec, VisualPrompt, IncludeImage, ConfirmPaid, PackTitle) Export
	// Snapshot primitives before calling GenerateImageContent: 1C BSL can alias
	// structure variables across nested server calls in a common module.
	PackKey = PackRec.Id;
	PackTitleText = PackRec.Title;
	PackBodyText = PackRec.Body;
	PackPromptText = PackRec.Prompt;
	R = NewResult();
	R.Success = True;
	R.ContentId = PackKey;
	R.Title = PackTitleText;
	R.Output = PackBodyText;
	R.Classification = "REAL-LOCAL";
	R.BatchCount = 1;
	R.PackId = PackKey;
	R.VisualPrompt = VisualPrompt;
	R.Records.Add(PackRec);
	R.StatusText = PackTitle + ": " + PackKey + " (text ready)";
	If ToBoolFlag(IncludeImage) Then
		Img = GenerateImageContent(VisualPrompt, "", "", "", 0, 0, ConfirmPaid, False);
		ImageErrorCode = Img.ErrorCode;
		ImageProviderCode = Img.Provider;
		ImageClass = Img.Classification;
		ImageMockFlag = Img.IsMock;
		ImageStatusText = Img.StatusText;
		ImageErrorText = Img.Error;
		ImageId = Img.ContentId;
		ImagePreview = Img.PreviewPath;
		ImageW = Img.Width;
		ImageH = Img.Height;
		R.ImageProvider = ImageProviderCode;
		R.ImageClassification = ImageClass;
		R.ImageErrorCode = ImageErrorCode;
		R.ImageIsMock = ImageMockFlag;
		R.PackId = PackKey;
		R.ContentId = PackKey;
		If Img.Success Then
			ImgRec = VerityContentStudioCore.LoadRecord(ImageId);
			ImgRec.PackId = PackKey;
			VerityContentStudioCore.UpdateRecord(ImgRec);
			R.ImageContentId = ImageId;
			R.PreviewPath = ImagePreview;
			R.Classification = ImageClass;
			R.IsMock = ImageMockFlag;
			R.Width = ImageW;
			R.Height = ImageH;
			R.Output = PackBodyText + Chars.LF + Chars.LF + "Image: " + ImageStatusText;
			R.StatusText = PackTitle + " (" + PackKey + " + " + ImageId + "): " + ImageClass;
		Else
			R.ImageContentId = "";
			R.Output = PackBodyText + Chars.LF + Chars.LF + "Image not generated (" + ImageErrorCode + "): " + ImageErrorText;
			R.StatusText = PackTitle + " text ready (" + PackKey + "); image not generated: " + ImageErrorCode;
		EndIf;
	EndIf;
	Return R;
EndFunction

Function NormalizeMemeStyle(Value) Export
	V = Lower(TrimAll(SafeStringValue(Value)));
	Allowed = New Array;
	Allowed.Add("absurd"); Allowed.Add("reaction"); Allowed.Add("relatable");
	Allowed.Add("gaming"); Allowed.Add("workplace"); Allowed.Add("tech"); Allowed.Add("random");
	idx = 0;
	While idx < Allowed.Count() Do
		If V = Allowed[idx] Then Return V; EndIf;
		idx = idx + 1;
	EndDo;
	Return "absurd";
EndFunction

Function SafeStringValue(Value)
	If TypeOf(Value) <> Type("String") Then Return ""; EndIf;
	Return Value;
EndFunction

Function MemeStudio(Topic, Style, TopText, BottomText, LanguageMode = "Auto", VariationSeed = 0, IncludeImage = False, ConfirmPaid = False) Export
	T = CleanInput(Topic, 1200);
	Top = SingleLine(TopText, 90);
	Bottom = SingleLine(BottomText, 90);
	St = NormalizeMemeStyle(Style);
	SeedBase = SeedFor(T + St);
	If St = "random" Then
		Pool = New Array;
		Pool.Add("absurd"); Pool.Add("reaction"); Pool.Add("relatable");
		Pool.Add("gaming"); Pool.Add("workplace"); Pool.Add("tech");
		St = PickVariant(SeedBase, Pool);
	EndIf;
	If IsBlankString(T) And IsBlankString(Top) And IsBlankString(Bottom) Then
		Return Fail("EmptyTopic", "Specify a meme idea or caption.");
	EndIf;
	If IsBlankString(T) Then T = TrimAll(Top + " " + Bottom); EndIf;
	Lang = FactoryLanguage(LanguageMode, T);
	Seed = SeedFor(T + St);
	If TypeOf(VariationSeed) = Type("Number") And VariationSeed <> 0 Then
		Seed = Seed + Int(VariationSeed) * 11;
	EndIf;
	If Lang = "Ukrainian" Then
		Hooks = New Array;
		Hooks.Add("РљРћР›Р " + SingleLine(T, 50));
		Hooks.Add("VERITY Р Р•РђР“РЈР„ РќРђ " + SingleLine(T, 45));
		Hooks.Add("РњРћРЇ Р“Р РЈРџРђ РџР Рћ " + SingleLine(T, 42));
		Payoffs = New Array;
		Payoffs.Add("Р† Р РђР—РћРњ Р’РР Р†РЁРР›Р Р—Р РћР‘РРўР РџР›РђРќ");
		Payoffs.Add("Рђ РќРђРЎРџР РђР’Р”Р† РџР РћРЎРўРћ РҐРћРўР†Р›Рћ РџР•Р§Р†Р’РљРЈ");
		Payoffs.Add("РќР† Р†РљР›Р†Р’, РўР†Р›Р¬РљР Р”Р РЈР–РќР†Р™ РҐРђРћРЎ");
	ElsIf Lang = "Russian" Then
		Hooks = New Array;
		Hooks.Add("РљРћР“Р”Рђ " + SingleLine(T, 50));
		Hooks.Add("VERITY Р Р•РђР“РР РЈР•Рў РќРђ " + SingleLine(T, 45));
		Hooks.Add("РњРћР™ Р§РђРў РџР Рћ " + SingleLine(T, 42));
		Payoffs = New Array;
		Payoffs.Add("Р Р’РњР•РЎРўР• РЎРћР‘Р РђР›Р Р¦Р•Р›Р«Р™ РљРћРќРўР•РќРў-РџР›РђРќ");
		Payoffs.Add("Рђ РќРђ РЎРђРњРћРњ Р”Р•Р›Р• РџР РћРЎРўРћ РҐРћРўР•Р›Р РџР•Р§Р•РќР¬Р•");
		Payoffs.Add("Р‘Р•Р— РљР›Р«РљРћР’, РўРћР›Р¬РљРћ Р”Р РЈР–Р•Р›Р®Р‘РќР«Р™ РҐРђРћРЎ");
	Else
		Hooks = New Array;
		Hooks.Add("WHEN " + SingleLine(T, 50));
		Hooks.Add("VERITY REACTS TO " + SingleLine(T, 45));
		Hooks.Add("MY TEAM CHAT ABOUT " + SingleLine(T, 42));
		Payoffs = New Array;
		Payoffs.Add("AND SOMEHOW SHIPPED A WHOLE CONTENT PLAN");
		Payoffs.Add("BUT IT JUST WANTED A COOKIE");
		Payoffs.Add("ZERO FANGS, MAXIMUM FRIENDLY CHAOS");
	EndIf;
	If IsBlankString(Top) Then Top = PickVariant(Seed, Hooks); EndIf;
	If IsBlankString(Bottom) Then Bottom = PickVariant(Seed + 2, Payoffs); EndIf;
	Concepts = "";
	k = 1;
	While k <= 3 Do
		Concepts = Concepts + "[" + String(k) + "] " + PickVariant(Seed + k * 3, Hooks) + " / " + PickVariant(Seed + k * 5, Payoffs) + Chars.LF;
		k = k + 1;
	EndDo;
	Visual = StudioVisualPrompt("Meme", T + " | " + Top + " / " + Bottom, St, VariationSeed);
	Body = "MEME STUDIO [" + Upper(St) + "]" + Chars.LF
		+ "Topic: " + T + Chars.LF
		+ "Top text: " + Top + Chars.LF
		+ "Bottom text: " + Bottom + Chars.LF
		+ "Concept variations:" + Chars.LF + Concepts
		+ "Image prompt: " + Visual + Chars.LF
		+ "Publishing: manual only; VERITY does not auto-publish to social networks." + Chars.LF
		+ Hashtags(T + " meme " + St);
	Rec = VerityContentStudioCore.NewRecord();
	Rec.Type = "Meme";
	Rec.Title = "Meme (" + St + "): " + VerityContentStudioCore.TitleFromText(T, "Idea");
	Rec.Prompt = T;
	Rec.Provider = "LocalCreativeEngine";
	Rec.Model = "verity-meme-v2";
	Rec.Parameters = "style=" + St + ";top=" + Top + ";bottom=" + Bottom + ";language=" + Lang + ";variation=" + String(VariationSeed);
	Rec.Category = "Meme";
	Rec.Tags = "meme, " + St + ", " + Lang;
	Rec.Body = Body;
	Rec.GeneratedBy = "Local";
	Rec = VerityContentStudioCore.CreateRecord(Rec);
	SetPackRoot(Rec);
	Return FinalizeFactoryPack(Rec, Visual, IncludeImage, ConfirmPaid, "Meme pack");
EndFunction

Function NormalizeSocialPlatform(Value) Export
	V = TrimAll(SafeStringValue(Value));
	Allowed = New Array;
	Allowed.Add("Instagram"); Allowed.Add("TikTok"); Allowed.Add("YouTube");
	Allowed.Add("X"); Allowed.Add("Facebook"); Allowed.Add("Telegram");
	idx = 0;
	While idx < Allowed.Count() Do
		If Lower(V) = Lower(Allowed[idx]) Then Return Allowed[idx]; EndIf;
		idx = idx + 1;
	EndDo;
	Return "Telegram";
EndFunction

Function NormalizeSocialTone(Value) Export
	V = Lower(TrimAll(SafeStringValue(Value)));
	Allowed = New Array;
	Allowed.Add("funny"); Allowed.Add("casual"); Allowed.Add("chaotic");
	Allowed.Add("informative"); Allowed.Add("promotional"); Allowed.Add("minimal");
	idx = 0;
	While idx < Allowed.Count() Do
		If V = Allowed[idx] Then Return V; EndIf;
		idx = idx + 1;
	EndDo;
	Return "casual";
EndFunction

Function SocialStudio(Platform, Topic, Tone, Count, IncludeImage = False, ConfirmPaid = False, LanguageMode = "Auto") Export
	P = NormalizeSocialPlatform(Platform);
	T = CleanInput(Topic, 2000);
	If IsBlankString(T) Then Return Fail("EmptyTopic", "Specify a social media idea."); EndIf;
	Tn = NormalizeSocialTone(Tone);
	Settings = VerityContentStudioCore.LoadSettings();
	ReqCount = 1;
	If Not IsBlankString(TrimAll(SafeStringValue(Count))) Then
		Try
			ReqCount = Number(TrimAll(Count));
		Except
			Return Fail("InvalidBatchCount", "Variant count must be numeric.");
		EndTry;
	EndIf;
	If ReqCount < 1 Then Return Fail("InvalidBatchCount", "Variant count must be at least 1."); EndIf;
	If ReqCount > Settings.MaxBatch Then Return Fail("BatchLimitExceeded", "Requested " + String(ReqCount) + ", limit " + String(Settings.MaxBatch) + "."); EndIf;
	Lang = FactoryLanguage(LanguageMode, T);
	PackSeed = SeedFor(T + P + Tn);
	PackId = "";
	R = NewResult();
	All = "";
	Visual = "";
	i = 1;
	While i <= ReqCount Do
		Seed = PackSeed + i * 7;
		PostOptions = New Array;
		CaptionOptions = New Array;
		If Lang = "Ukrainian" Then
			PostOptions.Add("РЎРІС–Р¶Р° С–РґРµСЏ РґР»СЏ " + P + ": " + SingleLine(T, 90));
			PostOptions.Add("Verity Р·С–Р±СЂР°Р»Р° РєРѕСЂРѕС‚РєРёР№ РґРѕРїРёСЃ: " + SingleLine(T, 90));
			PostOptions.Add("РџР»Р°РЅ РЅР° СЃСЊРѕРіРѕРґРЅС–: " + SingleLine(T, 90));
			CaptionOptions.Add("РєРѕСЂРѕС‚РєРѕ, СЃРјС–С€РЅРѕ, РїРѕ-Р»СЋРґСЃСЊРєРё");
			CaptionOptions.Add("Р·Р±РµСЂРµР¶Рё С–РґРµСЋ С‚Р° Р°РґР°РїС‚СѓР№ РїС–Рґ СЃРІС–Р№ РіРѕР»РѕСЃ");
			CaptionOptions.Add("РјР°Р»РµРЅСЊРєРёР№ РєСЂРѕРє вЂ” РІРµР»РёРєРёР№ СЃРјС–С…");
			Longer = "Р РѕР·РіРѕСЂРЅСѓС‚РёР№ РІР°СЂС–Р°РЅС‚ РґР»СЏ " + P + ": " + SingleLine(T, 220) + ". Р”РѕРґР°Р№ РѕРґРёРЅ РїСЂРёРєР»Р°Рґ, РѕРґРЅРµ Р·Р°РїРёС‚Р°РЅРЅСЏ РґРѕ Р°СѓРґРёС‚РѕСЂС–С— С‚Р° Р·Р°Р»РёС€ РїСЂРѕСЃС‚С–СЂ РґР»СЏ РІР»Р°СЃРЅРѕРіРѕ СЃС‚РёР»СЋ.";
		ElsIf Lang = "Russian" Then
			PostOptions.Add("РЎРІРµР¶Р°СЏ РёРґРµСЏ РґР»СЏ " + P + ": " + SingleLine(T, 90));
			PostOptions.Add("Verity СЃРѕР±СЂР°Р»Р° РєРѕСЂРѕС‚РєРёР№ РїРѕСЃС‚: " + SingleLine(T, 90));
			PostOptions.Add("РџР»Р°РЅ РЅР° СЃРµРіРѕРґРЅСЏ: " + SingleLine(T, 90));
			CaptionOptions.Add("РєРѕСЂРѕС‚РєРѕ, СЃРјРµС€РЅРѕ, РїРѕ-С‡РµР»РѕРІРµС‡РµСЃРєРё");
			CaptionOptions.Add("СЃРѕС…СЂР°РЅРё РёРґРµСЋ Рё Р°РґР°РїС‚РёСЂСѓР№ РїРѕРґ СЃРІРѕР№ РіРѕР»РѕСЃ");
			CaptionOptions.Add("РјР°Р»РµРЅСЊРєРёР№ С€Р°Рі вЂ” Р±РѕР»СЊС€РѕР№ СЃРјРµС…");
			Longer = "Р Р°СЃС€РёСЂРµРЅРЅС‹Р№ РІР°СЂРёР°РЅС‚ РґР»СЏ " + P + ": " + SingleLine(T, 220) + ". Р”РѕР±Р°РІСЊ РѕРґРёРЅ РїСЂРёРјРµСЂ, РѕРґРёРЅ РІРѕРїСЂРѕСЃ Рє Р°СѓРґРёС‚РѕСЂРёРё Рё РѕСЃС‚Р°РІСЊ РјРµСЃС‚Рѕ РґР»СЏ СЃРѕР±СЃС‚РІРµРЅРЅРѕРіРѕ СЃС‚РёР»СЏ.";
		Else
			PostOptions.Add("Fresh " + P + " idea: " + SingleLine(T, 90));
			PostOptions.Add("Verity drafted a quick post: " + SingleLine(T, 90));
			PostOptions.Add("Today's content prompt: " + SingleLine(T, 90));
			CaptionOptions.Add("short, friendly, slightly chaotic");
			CaptionOptions.Add("save it and adapt to your own voice");
			CaptionOptions.Add("one small step, one good laugh");
			Longer = "Longer " + P + " draft: " + SingleLine(T, 220) + ". Add one concrete example, one question for your audience and leave room for your own voice.";
		EndIf;
		Post = PickVariant(Seed, PostOptions);
		Caption = PickVariant(Seed + 1, CaptionOptions);
		Tags = Hashtags(T + " " + P);
		Visual = "friendly yellow spherical Verity companion illustrating " + SingleLine(T, 140) + " for " + P + ", " + Tn + " tone, clean composition, no text artifacts, no scary features";
		Body = "[" + String(i) + "] " + "Platform: " + P + " | Tone: " + Tn + Chars.LF
			+ "Post text: " + Post + Chars.LF
			+ "Short caption: " + Caption + Chars.LF
			+ "Longer description: " + Longer + Chars.LF
			+ "Hashtags: " + Tags + Chars.LF
			+ "Suggested visual concept: " + Visual + Chars.LF
			+ "Image prompt: " + Visual + Chars.LF
			+ "Publishing: manual only. No official platform integration and no automatic publishing.";
		Rec = VerityContentStudioCore.NewRecord();
		Rec.Type = "SocialPost";
		Rec.Title = P + " #" + String(i) + " (" + Tn + "): " + VerityContentStudioCore.TitleFromText(T, "Post");
		Rec.Prompt = T;
		Rec.Provider = "LocalCreativeEngine";
		Rec.Model = "verity-social-v2";
		Rec.Parameters = "platform=" + P + ";tone=" + Tn + ";variant=" + String(i) + ";language=" + Lang + ";structure=post+caption+description+hashtags+visual";
		Rec.Category = "Social";
		Rec.Tags = "social, " + P + ", " + Tn + ", " + Lang;
		Rec.Body = Body;
		Rec.GeneratedBy = "Local";
		Rec = VerityContentStudioCore.CreateRecord(Rec);
		If IsBlankString(PackId) Then
			PackId = Rec.Id;
		EndIf;
		Rec.PackId = PackId;
		VerityContentStudioCore.UpdateRecord(Rec);
		R.Records.Add(Rec);
		If i > 1 Then All = All + Chars.LF + "-----" + Chars.LF; EndIf;
		All = All + "[" + Rec.Id + "] " + Body;
		i = i + 1;
	EndDo;
	R.Success = True;
	R.BatchCount = ReqCount;
	R.ContentId = R.Records[0].Id;
	R.PackId = PackId;
	R.Output = All;
	R.VisualPrompt = Visual;
	R.Classification = "REAL-LOCAL";
	R.StatusText = "Social pack ready (" + P + ", " + String(ReqCount) + " variant(s)): " + PackId;
	If ToBoolFlag(IncludeImage) Then
		Img = GenerateImageContent(Visual, "", "", "", 0, 0, ConfirmPaid, False);
		R.ImageProvider = Img.Provider;
		R.ImageClassification = Img.Classification;
		R.ImageErrorCode = Img.ErrorCode;
		If Img.Success Then
			ImgRec = VerityContentStudioCore.LoadRecord(Img.ContentId);
			ImgRec.PackId = PackId;
			VerityContentStudioCore.UpdateRecord(ImgRec);
			R.ImageContentId = Img.ContentId;
			R.PreviewPath = Img.PreviewPath;
			R.Classification = Img.Classification;
			R.IsMock = Img.IsMock;
			R.StatusText = "Social pack (" + PackId + ") + image (" + Img.ContentId + "): " + Img.Classification;
			R.Output = All + Chars.LF + Chars.LF + "Image: " + Img.StatusText;
			If Img.Records.Count() > 0 Then R.Records.Add(Img.Records[0]); EndIf;
		Else
			R.Output = All + Chars.LF + Chars.LF + "Image not generated (" + Img.ErrorCode + "): " + Img.Error;
			R.StatusText = "Social pack text ready (" + PackId + "); image not generated: " + Img.ErrorCode;
			If Img.Records.Count() > 0 Then R.Records.Add(Img.Records[0]); EndIf;
		EndIf;
	EndIf;
	Return R;
EndFunction

Function NormalizeCharacterStyle(Value) Export
	V = Lower(TrimAll(SafeStringValue(Value)));
	Allowed = New Array;
	Allowed.Add("friendly-3d"); Allowed.Add("cartoon"); Allowed.Add("storybook"); Allowed.Add("minimal-2d");
	idx = 0;
	While idx < Allowed.Count() Do
		If V = Allowed[idx] Then Return V; EndIf;
		idx = idx + 1;
	EndDo;
	Return "friendly-3d";
EndFunction

Function NormalizeCharacterVariation(Value) Export
	V = Lower(TrimAll(SafeStringValue(Value)));
	Allowed = New Array;
	Allowed.Add("portrait"); Allowed.Add("expression"); Allowed.Add("pose"); Allowed.Add("outfit");
	idx = 0;
	While idx < Allowed.Count() Do
		If V = Allowed[idx] Then Return V; EndIf;
		idx = idx + 1;
	EndDo;
	Return "portrait";
EndFunction

Function CharacterProfileStudio(Name, Appearance, Personality, VisualStyle, Setting, VariationKind = "portrait", IncludeImage = False, ConfirmPaid = False, LanguageMode = "Auto", VariationSeed = 0) Export
	N = SingleLine(Name, 80);
	If IsBlankString(N) Then Return Fail("EmptyCharacterName", "Specify a character name."); EndIf;
	App = CleanInput(Appearance, 800);
	Pers = CleanInput(Personality, 800);
	St = CleanInput(Setting, 800);
	VS = NormalizeCharacterStyle(VisualStyle);
	VK = NormalizeCharacterVariation(VariationKind);
	If IsBlankString(App) Then App = "friendly yellow spherical companion, expressive dark eyes, small smile"; EndIf;
	If IsBlankString(Pers) Then Pers = "curious, kind, funny"; EndIf;
	If IsBlankString(St) Then St = "creative studio"; EndIf;
	Lang = FactoryLanguage(LanguageMode, N + " " + Pers + " " + St);
	Visual = "original user-created character " + N + ", appearance: " + SingleLine(App, 220)
		+ ", personality: " + SingleLine(Pers, 160) + ", visual style: " + VS
		+ ", setting: " + SingleLine(St, 160) + ", " + VK + " variation"
		+ ", distinct from the Verity mascot, safe for work, no scary features";
	Body = "CHARACTER PROFILE" + Chars.LF
		+ "Name: " + N + Chars.LF
		+ "Appearance: " + App + Chars.LF
		+ "Personality: " + Pers + Chars.LF
		+ "Visual style: " + VS + Chars.LF
		+ "Setting: " + St + Chars.LF
		+ "Variation kind: " + VK + " | Variation seed: " + String(VariationSeed) + Chars.LF + Chars.LF
		+ "Structured reference prompt: " + Visual + Chars.LF
		+ "Identity note: text-only prompt consistency; no reference-image conditioning in the current adapter, so exact visual identity is not guaranteed." + Chars.LF
		+ "Image prompt: " + Visual;
	Rec = VerityContentStudioCore.NewRecord();
	Rec.Type = "Character";
	Rec.Title = "Character: " + N + " (" + VK + ")";
	Rec.Prompt = Visual;
	Rec.Provider = "LocalCreativeEngine";
	Rec.Model = "verity-character-v2";
	Rec.Parameters = "name=" + N + ";style=" + VS + ";variationKind=" + VK + ";language=" + Lang + ";variation=" + String(VariationSeed);
	Rec.Category = "Character";
	Rec.Tags = "character, " + VK + ", " + VS + ", " + Lang;
	Rec.Body = Body;
	Rec.GeneratedBy = "Local";
	Rec = VerityContentStudioCore.CreateRecord(Rec);
	SetPackRoot(Rec);
	Return FinalizeFactoryPack(Rec, Visual, IncludeImage, ConfirmPaid, "Character profile");
EndFunction

Function CharacterVariation(ProfileId, VariationKind = "portrait", IncludeImage = False, ConfirmPaid = False) Export
	If Not VerityContentStudioCore.ValidId(ProfileId) Then
		Return Fail("InvalidContentId", "Character profile was not found.");
	EndIf;
	If Not VerityContentStudioCore.RecordExists(ProfileId) Then
		Return Fail("ContentNotFound", "Character profile was not found.");
	EndIf;
	Base = VerityContentStudioCore.LoadRecord(ProfileId);
	N = ExtractParam(Base.Parameters, "name=");
	VS = ExtractParam(Base.Parameters, "style=");
	Seed = 0;
	VarRaw = ExtractParam(Base.Parameters, "variation=");
	If Not IsBlankString(VarRaw) Then
		Try
			Seed = Number(VarRaw);
		Except
			Seed = 0;
		EndTry;
	EndIf;
	App = "";
	Pers = "";
	St = "";
	Lines = StrSplit(Base.Body, Chars.LF);
	idx = 0;
	While idx < Lines.Count() Do
		If Left(Lines[idx], 12) = "Appearance: " Then App = Mid(Lines[idx], 13); EndIf;
		If Left(Lines[idx], 13) = "Personality: " Then Pers = Mid(Lines[idx], 14); EndIf;
		If Left(Lines[idx], 8) = "Setting: " Then St = Mid(Lines[idx], 9); EndIf;
		idx = idx + 1;
	EndDo;
	R = CharacterProfileStudio(N, App, Pers, VS, St, VariationKind, IncludeImage, ConfirmPaid, "Auto", Seed + 1);
	If R.Success Then
		VarRec = VerityContentStudioCore.LoadRecord(R.ContentId);
		VarRec.PackId = Base.PackId;
		If IsBlankString(VarRec.PackId) Then VarRec.PackId = ProfileId; EndIf;
		VerityContentStudioCore.UpdateRecord(VarRec);
		R.PackId = VarRec.PackId;
	EndIf;
	Return R;
EndFunction

Function NormalizeSceneCount(Value) Export
	N = 3;
	If TypeOf(Value) = Type("Number") Then
		N = Int(Value);
	ElsIf TypeOf(Value) = Type("String") And Not IsBlankString(TrimAll(Value)) Then
		Try
			N = Int(Number(TrimAll(Value)));
		Except
			N = 3;
		EndTry;
	EndIf;
	If N < 1 Then N = 1; EndIf;
	If N > 6 Then N = 6; EndIf;
	Return N;
EndFunction

Function StoryStudio(Idea, Characters, Setting, Tone, Length, SceneCount, IllustrateScenes = False, ConfirmPaid = False, LanguageMode = "Auto") Export
	Pr = CleanInput(Idea, 1500);
	If IsBlankString(Pr) Then Return Fail("EmptyPremise", "Specify a story idea."); EndIf;
	Ch = SingleLine(Characters, 200);
	If IsBlankString(Ch) Then Ch = "Verity"; EndIf;
	St = SingleLine(Setting, 200);
	If IsBlankString(St) Then St = "creative studio"; EndIf;
	Tn = SingleLine(Tone, 60);
	If IsBlankString(Tn) Then Tn = "playful"; EndIf;
	Ln = Lower(SingleLine(Length, 20));
	If Ln <> "short" And Ln <> "medium" And Ln <> "long" Then Ln = "medium"; EndIf;
	Scenes = NormalizeSceneCount(SceneCount);
	Lang = FactoryLanguage(LanguageMode, Pr + " " + Ch + " " + St);
	Seed = SeedFor(Pr + Ch + St + Tn);
	Beats = New Array;
	Beats.Add("the unexpected invitation");
	Beats.Add("a tiny misunderstanding");
	Beats.Add("a clever friendly fix");
	Beats.Add("an absurd reveal");
	Beats.Add("one last brave step");
	Beats.Add("a warm ending");
	StoryText = "TITLE: " + VerityContentStudioCore.TitleFromText(Pr, "Story") + Chars.LF
		+ "IDEA: " + Pr + Chars.LF + "CHARACTERS: " + Ch + " | SETTING: " + St + Chars.LF
		+ "TONE: " + Tn + " | LENGTH: " + Ln + " | SCENES: " + String(Scenes) + Chars.LF + Chars.LF;
	ScenePrompts = "";
	k = 1;
	While k <= Scenes Do
		Beat = PickVariant(Seed + k * 13, Beats);
		Desc = "Scene " + String(k) + ": " + Ch + " in " + St + " faces " + Beat + " connected to '" + SingleLine(Pr, 100) + "'.";
		LinesDlg = New Array;
		LinesDlg.Add("Wait, did that button just plan our day?");
		LinesDlg.Add("One small step and we improvise the rest!");
		LinesDlg.Add("This is absurd. Let's make it wholesome.");
		Dlg = "Dialogue: '" + PickVariant(Seed + k * 5, LinesDlg) + "'";
		PromptK = StudioVisualPrompt("StoryScene", Desc, Tn, k);
		ScenePrompts = ScenePrompts + "Scene " + String(k) + " image prompt: " + PromptK + Chars.LF;
		StoryText = StoryText + Desc + Chars.LF + Dlg + Chars.LF + Chars.LF;
		k = k + 1;
	EndDo;
	Visual = StudioVisualPrompt("Story", Pr + " | " + Ch + " | " + St, Tn, 0);
	StoryText = StoryText + "Story text: " + Ch + " followed the bright thread of '" + SingleLine(Pr, 160) + "' through " + St
		+ ", turning " + Tn + " surprises into a plan that anyone could finish with one kind action." + Chars.LF + Chars.LF
		+ ScenePrompts
		+ "Ending: the saved draft is ready for a manual edit or a scene illustration." + Chars.LF
		+ "Illustration note: scene images are generated only after explicit user confirmation.";
	Rec = VerityContentStudioCore.NewRecord();
	Rec.Type = "Story";
	Rec.Title = "Story (" + Tn + ", " + String(Scenes) + " scenes): " + VerityContentStudioCore.TitleFromText(Pr, "Story");
	Rec.Prompt = Pr;
	Rec.Provider = "LocalCreativeEngine";
	Rec.Model = "verity-story-v2";
	Rec.Parameters = "genre=" + Tn + ";hero=" + Ch + ";length=" + Ln + ";scenes=" + String(Scenes) + ";sceneOrder=1-" + String(Scenes) + ";setting=" + St + ";language=" + Lang;
	Rec.Category = "Story";
	Rec.Tags = "story, " + Tn + ", " + Lang + ", " + String(Scenes) + "-scenes";
	Rec.Body = StoryText;
	Rec.GeneratedBy = "Local";
	Rec = VerityContentStudioCore.CreateRecord(Rec);
	SetPackRoot(Rec);
	Return FinalizeFactoryPack(Rec, Visual, IllustrateScenes, ConfirmPaid, "Story pack");
EndFunction

Function RandomChaosStudio(SeedValue = 0, IncludeImage = False, ConfirmPaid = False, Variations = 1, Reroll = "") Export
	Settings = VerityContentStudioCore.LoadSettings();
	Count = 1;
	If TypeOf(Variations) = Type("Number") Then
		Count = Int(Variations);
	EndIf;
	If Count < 1 Then Count = 1; EndIf;
	If Count > Settings.MaxBatch Then Count = Settings.MaxBatch; EndIf;
	Seed = 0;
	If TypeOf(SeedValue) = Type("Number") And SeedValue > 0 Then
		Seed = Int(SeedValue);
	Else
		Seed = SeedFor(String(CurrentUniversalDate()) + String(CurrentDate()));
	EndIf;
	Characters = New Array;
	Characters.Add("a polite yellow sphere with a campaign slogan");
	Characters.Add("a sleep-deprived robot poet");
	Characters.Add("a very serious bakery assistant");
	Characters.Add("a tiny Mars mayor");
	Characters.Add("a confused time-traveling intern");
	Locations = New Array;
	Locations.Add("on a sugar-powered Mars");
	Locations.Add("inside a sentient office printer");
	Locations.Add("at the moon's first cookie summit");
	Locations.Add("in a parallel universe where meetings are songs");
	Locations.Add("aboard a very slow rocket");
	Objects = New Array;
	Objects.Add("a suspiciously cheerful stapler");
	Objects.Add("a map that redraws itself");
	Objects.Add("a teacup of unlimited plot twists");
	Objects.Add("a rubber duck with a business plan");
	Objects.Add("a button labeled 'do not press twice'");
	Events = New Array;
	Events.Add("accidentally wins an election");
	Events.Add("starts a wildly successful bakery");
	Events.Add("gets blamed for a very polite alien invasion");
	Events.Add("turns a team meeting into a musical");
	Events.Add("discovers the office cat is the real manager");
	Humors = New Array;
	Humors.Add("absurd"); Humors.Add("reaction"); Humors.Add("relatable");
	Humors.Add("gaming"); Humors.Add("workplace"); Humors.Add("tech");
	Visuals = New Array;
	Visuals.Add("bright playful studio illustration");
	Visuals.Add("cozy editorial cartoon glow");
	Visuals.Add("polished cinematic comedy frame");
	Visuals.Add("clean graphic poster composition");
	RerollKey = Lower(TrimAll(SafeStringValue(Reroll)));
	Offset = 0;
	If RerollKey = "character" Then Offset = 101;
	ElsIf RerollKey = "setting" Then Offset = 202;
	ElsIf RerollKey = "object" Then Offset = 303;
	ElsIf RerollKey = "event" Then Offset = 404;
	ElsIf RerollKey = "humor" Then Offset = 505;
	ElsIf RerollKey = "visual" Then Offset = 606;
	EndIf;
	PackId = "";
	FirstIdea = "";
	R = NewResult();
	All = "";
	Visual = "";
	idx = 1;
	While idx <= Count Do
		LocalSeed = Seed + Offset + (idx - 1) * 37;
		Who = PickVariant(LocalSeed, Characters);
		Where = PickVariant(LocalSeed + 11, Locations);
		What = PickVariant(LocalSeed + 23, Objects);
		Happens = PickVariant(LocalSeed + 31, Events);
		Humor = PickVariant(LocalSeed + 43, Humors);
		Look = PickVariant(LocalSeed + 53, Visuals);
		Idea = Who + " " + Where + " finds " + What + " and " + Happens + ".";
		Caption = "RANDOM CHAOS [" + Humor + "]: " + Idea + " Zero fangs, maximum friendly nonsense.";
		Visual = "original absurd comedy scene: " + Idea + ", " + Look + ", clean composition, no text artifacts, no fangs, no claws, no horror";
		Body = "RANDOM CHAOS STUDIO" + Chars.LF
			+ "Seed: " + String(LocalSeed) + " | Variation: " + String(idx) + "/" + String(Count) + " | Humor: " + Humor + Chars.LF
			+ "Character: " + Who + Chars.LF + "Setting: " + Where + Chars.LF
			+ "Object: " + What + Chars.LF + "Event: " + Happens + Chars.LF
			+ "Idea: " + Idea + Chars.LF + "Caption: " + Caption + Chars.LF
			+ "Image prompt: " + Visual + Chars.LF
			+ "Publishing: manual only.";
		Rec = VerityContentStudioCore.NewRecord();
		Rec.Type = "Chaos";
		Rec.Title = "Chaos #" + String(idx) + " (" + Humor + "): " + VerityContentStudioCore.TitleFromText(Idea, "Chaos");
		Rec.Prompt = Idea;
		Rec.Provider = "LocalCreativeEngine";
		Rec.Model = "verity-chaos-v2";
		Rec.Parameters = "seed=" + String(LocalSeed) + ";humor=" + Humor + ";variation=" + String(idx) + ";reroll=" + RerollKey;
		Rec.Category = "Random Chaos";
		Rec.Tags = "chaos, " + Humor;
		Rec.Body = Body;
		Rec.GeneratedBy = "Local";
		Rec = VerityContentStudioCore.CreateRecord(Rec);
		If IsBlankString(PackId) Then
			PackId = Rec.Id;
		EndIf;
		Rec.PackId = PackId;
		VerityContentStudioCore.UpdateRecord(Rec);
		R.Records.Add(Rec);
		If idx > 1 Then All = All + Chars.LF + "-----" + Chars.LF; EndIf;
		All = All + Body;
		If idx = 1 Then FirstIdea = Idea; EndIf;
		idx = idx + 1;
	EndDo;
	R.Success = True;
	R.BatchCount = Count;
	R.ContentId = R.Records[0].Id;
	R.PackId = PackId;
	R.ChaosMode = "RandomChaos";
	R.ChaosSeed = String(Seed + Offset);
	R.ChaosTopic = FirstIdea;
	R.Caption = "Zero fangs, maximum friendly nonsense.";
	R.VisualPrompt = Visual;
	R.Output = All;
	R.Classification = "REAL-LOCAL";
	R.StatusText = "Random Chaos pack ready (" + String(Count) + " variation(s)): " + PackId;
	If ToBoolFlag(IncludeImage) Then
		Img = GenerateImageContent(Visual, "", "", "", 0, 0, ConfirmPaid, True);
		R.ImageProvider = Img.Provider;
		R.ImageClassification = Img.Classification;
		R.ImageErrorCode = Img.ErrorCode;
		If Img.Success Then
			ImgRec = VerityContentStudioCore.LoadRecord(Img.ContentId);
			ImgRec.PackId = PackId;
			VerityContentStudioCore.UpdateRecord(ImgRec);
			R.ImageContentId = Img.ContentId;
			R.PreviewPath = Img.PreviewPath;
			R.Classification = Img.Classification;
			R.IsMock = Img.IsMock;
			R.StatusText = "Random Chaos pack (" + PackId + ") + image (" + Img.ContentId + "): " + Img.Classification;
			If Img.Records.Count() > 0 Then R.Records.Add(Img.Records[0]); EndIf;
		Else
			R.StatusText = "Random Chaos text ready (" + PackId + "); image not generated: " + Img.ErrorCode;
			If Img.Records.Count() > 0 Then R.Records.Add(Img.Records[0]); EndIf;
		EndIf;
	EndIf;
	Return R;
EndFunction

Function VerityStudioSuggestion(Workspace, SeedValue = 0) Export
	Seed = SeedFor(SafeStringValue(Workspace));
	If TypeOf(SeedValue) = Type("Number") And SeedValue <> 0 Then
		Seed = Seed + Int(SeedValue) * 17;
	EndIf;
	W = Lower(TrimAll(SafeStringValue(Workspace)));
	Ideas = New Array;
	Mood = "Thinking";
	If W = "meme" Then
		Ideas.Add("A yellow AI creature accidentally becomes the president of Mars");
		Ideas.Add("Verity opens a very serious bakery for confused robots");
		Ideas.Add("My brain hears 'one quick task' and drafts a whole content factory");
		Mood = "Laughing";
	ElsIf W = "social" Then
		Ideas.Add("Three tiny habits that make creative work feel lighter");
		Ideas.Add("A friendly behind-the-scenes look at the AI Content Studio");
		Ideas.Add("What a polite yellow sphere would post on launch day");
		Mood = "Smug";
	ElsIf W = "character" Then
		Ideas.Add("Nova, a curious moon engineer with a pocket notebook");
		Ideas.Add("Bram, a dramatic office stapler who writes poetry");
		Ideas.Add("Lumi, a kind bakery robots' apprentice");
		Mood = "Curious";
	ElsIf W = "story" Then
		Ideas.Add("A tiny Mars mayor loses the map to the best cookie shop");
		Ideas.Add("A friendly robot discovers that compliments fix almost everything");
		Ideas.Add("The studio buttons start singing during a Monday meeting");
		Mood = "Excited";
	ElsIf W = "chaos" Then
		Ideas.Add("A suspiciously cheerful stapler wins the moon election");
		Ideas.Add("Verity runs a bakery inside a sentient printer");
		Mood = "Mischievous";
	Else
		Ideas.Add("A cute yellow AI creature accidentally becomes the ruler of Mars");
		Ideas.Add("Verity explains quantum cats with one very serious diagram");
		Ideas.Add("A polite yellow sphere tries to organize the world's nicest chaos");
		Mood = "Happy";
	EndIf;
	R = NewResult();
	R.Success = True;
	R.Title = "Verity idea";
	R.ContentId = PickVariant(Seed, Ideas);
	R.Caption = Mood;
	R.VisualPrompt = StudioVisualPrompt(W, R.ContentId, "friendly", 0);
	R.StatusText = "Verity suggests: " + R.ContentId;
	R.Output = R.StatusText + Chars.LF + "Mood: " + Mood;
	Return R;
EndFunction

#endregion