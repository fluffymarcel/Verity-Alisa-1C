#region ExternalConnectionModule

// VERITY ALISA AI - narrow COM/ExternalConnection facade (Stage 046).
// Stage 049: preferences and conversation history metadata added. All dialogue
// generation, session isolation, preference validation and persistence live in
// VerityConversationController / VerityConversationCore. This module validates
// primitive inputs, delegates, and returns delimited strings the COM client
// can consume. No arbitrary code execution, no shell, no filesystem.
// NOTE: 'For' loops fail to initialize in this module type; use 'While'.
// NOTE: caller-supplied conversation IDs are validated inside the Core.

Function VerityBridge_Ping() Export
	State = VerityConversationController.GetState();
	Return "bridge=verity-external-bridge-v1|configuration=VerityAlisaAI|platform=8.3.27.1859|coreAvailable=true|coreMood=" + State.Mood + "|coreExpression=" + State.Expression;
EndFunction

Function VerityBridge_MigrationStatus() Export
	Return "Status=" + VerityConversationCore.MigrationStatus();
EndFunction


Function VerityBridge_NewConversation() Export
	Id = VerityConversationController.NewConversation();
	Return "ConversationId=" + Id + "|Error=";
EndFunction

Function VerityBridge_ListConversations() Export
	Ids = VerityConversationController.ListConversations();
	S = "";
	idx = 0;
	While idx < Ids.Count() Do
		S = S + Ids[idx] + "~";
		idx = idx + 1;
	EndDo;
	Return S;
EndFunction

// Newest-first conversation summaries: id;title;created;updated;count;active~
// Field separators inside a title are masked so the record stays parseable.
Function VerityBridge_ListConversationsDetailed() Export
	Summaries = VerityConversationController.ListConversationSummaries();
	S = "";
	idx = 0;
	While idx < Summaries.Count() Do
		E = Summaries[idx];
		Title = StrReplace(E.Title, ";", "%3B");
		Title = StrReplace(Title, "~", "%7E");
		Title = StrReplace(Title, "|", "%7C");
		Active = "false";
		If E.IsActive Then
			Active = "true";
		EndIf;
		S = S + "id=" + E.ConversationId + ";title=" + Title + ";created=" + E.Created
			+ ";updated=" + E.Updated + ";count=" + String(E.MessageCount) + ";active=" + Active + "~";
		idx = idx + 1;
	EndDo;
	Return S;
EndFunction

Function VerityBridge_DeleteConversation(Id) Export
	If TypeOf(Id) <> Type("String") Then
		Id = "";
	EndIf;
	R = VerityConversationController.DeleteConversation(Id);
	Deleted = "false";
	If R.Deleted Then
		Deleted = "true";
	EndIf;
	Return "Deleted=" + Deleted + "|ConversationId=" + R.ConversationId + "|NewActiveId=" + R.NewActiveId + "|Error=" + R.Error;
EndFunction

Function VerityBridge_LoadPreferences() Export
	P = VerityConversationController.LoadPreferences();
	Vis = "false";
	If P.CharacterVisibility Then
		Vis = "true";
	EndIf;
	Motion = "false";
	If P.ReducedMotion Then
		Motion = "true";
	EndIf;
	Ts = "false";
	If P.ShowTimestamps Then
		Ts = "true";
	EndIf;
	St = "false";
	If P.ShowStatus Then
		St = "true";
	EndIf;
	Return "ThemeMode=" + P.ThemeMode + "|ReducedMotion=" + Motion + "|CharacterVisibility=" + Vis
		+ "|LanguageMode=" + P.LanguageMode + "|ShowTimestamps=" + Ts + "|ShowStatus=" + St;
EndFunction

Function VerityBridge_SavePreferences(Theme, Motion, Visibility, Language, ShowTimestamps, ShowStatus) Export
	VerityConversationController.SavePreferences(Theme, Motion, Visibility, Language, ShowTimestamps, ShowStatus);
	Return VerityBridge_LoadPreferences();
EndFunction

Function VerityBridge_RestoreConversation(Id) Export
	Ok = VerityConversationController.RestoreConversation(Id);
	If Ok Then
		Return "Restored=true|ConversationId=" + Id + "|Error=";
	Else
		Return "Restored=false|ConversationId=" + Id + "|Error=InvalidConversationId";
	EndIf;
EndFunction

Function VerityBridge_SendMessageTo(Id, Text) Export
	If TypeOf(Id) <> Type("String") Then Id = ""; EndIf;
	If TypeOf(Text) <> Type("String") Then Text = ""; EndIf;
	R = VerityConversationController.SendMessageTo(Id, Text);
	Reply = StrReplace(R.Reply, "|", "%7C");
	Return "ConversationId=" + R.ConversationId + "|Reply=" + Reply + "|Mood=" + R.Mood + "|Expression=" + R.Expression + "|Error=" + R.Error;
EndFunction

Function VerityBridge_GetHistoryFor(Id) Export
	If TypeOf(Id) <> Type("String") Then Id = ""; EndIf;
	H = VerityConversationController.GetHistoryFor(Id);
	idx = 0;
	S = "";
	While idx < H.Count() Do
		E = H[idx];
		Txt = StrReplace(E.text, "~", "%7E");
		Txt = StrReplace(Txt, ";", "%3B");
		S = S + "role=" + E.role + ";text=" + Txt + ";time=" + E.time + "~";
		idx = idx + 1;
	EndDo;
	Return S;
EndFunction

Function VerityBridge_GetStateFor(Id) Export
	If TypeOf(Id) <> Type("String") Then Id = ""; EndIf;
	R = VerityConversationController.GetStateFor(Id);
	Return "ConversationId=" + R.ConversationId + "|Reply=" + R.Reply + "|Mood=" + R.Mood + "|Expression=" + R.Expression + "|Error=" + R.Error;
EndFunction

Function VerityBridge_SaySomethingTo(Id) Export
	If TypeOf(Id) <> Type("String") Then Id = ""; EndIf;
	R = VerityConversationController.SaySomethingTo(Id);
	Reply = StrReplace(R.Reply, "|", "%7C");
	Return "ConversationId=" + R.ConversationId + "|Reply=" + Reply + "|Mood=" + R.Mood + "|Expression=" + R.Expression + "|Error=" + R.Error;
EndFunction

Function VerityBridge_ResetConversation(Id) Export
	If TypeOf(Id) <> Type("String") Then Id = ""; EndIf;
	R = VerityConversationController.ResetConversation(Id);
	Return "ConversationId=" + R.ConversationId + "|Mood=" + R.Mood + "|Expression=" + R.Expression + "|Error=" + R.Error;
EndFunction

Function VerityBridge_SendMessage(Text) Export
	If TypeOf(Text) <> Type("String") Then Text = ""; EndIf;
	R = VerityConversationController.SendMessage(Text);
	Reply = StrReplace(R.Reply, "|", "%7C");
	Return "ConversationId=" + R.ConversationId + "|Reply=" + Reply + "|Mood=" + R.Mood + "|Expression=" + R.Expression + "|Error=" + R.Error;
EndFunction

Function VerityBridge_GetHistory() Export
	Return VerityBridge_GetHistoryFor(VerityConversationController.ActiveConversation());
EndFunction

Function VerityBridge_GetState() Export
	R = VerityConversationController.GetState();
	Return "Reply=" + R.Reply + "|Mood=" + R.Mood + "|Expression=" + R.Expression;
EndFunction

Function VerityBridge_SaySomething() Export
	R = VerityConversationController.SaySomething();
	Reply = StrReplace(R.Reply, "|", "%7C");
	Return "Reply=" + Reply + "|Mood=" + R.Mood + "|Expression=" + R.Expression;
EndFunction

Function VerityBridge_ResetSession() Export
	R = VerityConversationController.ResetSession();
	Return "Reply=" + R.Reply + "|Mood=" + R.Mood + "|Expression=" + R.Expression;
EndFunction

Function VerityBridge_ContentEsc(Value) Export
	If TypeOf(Value) <> Type("String") Then
		If Value = Undefined Then
			Return "";
		EndIf;
		Value = String(Value);
	EndIf;
	S = StrReplace(Value, "|", "%7C");
	S = StrReplace(S, Chars.CR, "");
	S = StrReplace(S, Chars.LF, "%0A");
	If StrLen(S) > 6000 Then
		S = Left(S, 6000);
	EndIf;
	Return S;
EndFunction

Function VerityBridge_ContentNum(Value) Export
	S = StrReplace(String(Value), Chars.NBSP, "");
	Return StrReplace(S, " ", "");
EndFunction

Function VerityBridge_ContentBool(Value) Export
	If TypeOf(Value) = Type("Boolean") And Value Then
		Return "true";
	EndIf;
	Return "false";
EndFunction

Function VerityBridge_ContentResult(R) Export
	If TypeOf(R) <> Type("Structure") Then
		Return "success=false|errorCode=Internal|error=UnexpectedResult";
	EndIf;
	P = "";
	Try
		P = R.Provider;
	Except
		P = "";
	EndTry;
	S = "success=" + VerityBridge_ContentBool(R.Success);
	S = S + "|errorCode=" + VerityBridge_ContentEsc(R.ErrorCode);
	S = S + "|error=" + VerityBridge_ContentEsc(R.Error);
	S = S + "|contentId=" + VerityBridge_ContentEsc(R.ContentId);
	S = S + "|title=" + VerityBridge_ContentEsc(R.Title);
	S = S + "|output=" + VerityBridge_ContentEsc(R.Output);
	S = S + "|previewPath=" + VerityBridge_ContentEsc(R.PreviewPath);
	S = S + "|status=" + VerityBridge_ContentEsc(R.StatusText);
	S = S + "|batchCount=" + VerityBridge_ContentNum(R.BatchCount);
	S = S + "|usageUnits=" + VerityBridge_ContentNum(R.UsageUnits);
	S = S + "|isMock=" + VerityBridge_ContentBool(R.IsMock);
	S = S + "|classification=" + VerityBridge_ContentEsc(R.Classification);
	S = S + "|exportedPath=" + VerityBridge_ContentEsc(R.ExportedPath);
	S = S + "|exportFormat=" + VerityBridge_ContentEsc(R.ExportFormat);
	S = S + "|provider=" + VerityBridge_ContentEsc(P);
	Try
		S = S + "|packId=" + VerityBridge_ContentEsc(R.PackId);
	Except
		S = S + "|packId=";
	EndTry;
	Try
		S = S + "|width=" + String(R.Width) + "|height=" + String(R.Height);
	Except
		S = S + "|width=0|height=0";
	EndTry;
	Return S;
EndFunction

Function VerityBridge_Content_ProviderStatus() Export
	Return VerityImageProviderServer.ProviderStatusText();
EndFunction

Function VerityBridge_Content_Capability(ProviderCode) Export
	If TypeOf(ProviderCode) <> Type("String") Then
		ProviderCode = "";
	EndIf;
	C = VerityImageProviderServer.Capability(ProviderCode);
	Models = "";
	idx = 0;
	While idx < C.Models.Count() Do
		If idx > 0 Then
			Models = Models + ",";
		EndIf;
		Models = Models + C.Models[idx];
		idx = idx + 1;
	EndDo;
	S = "provider=" + C.Provider;
	S = S + "|classification=" + C.Classification;
	S = S + "|configured=" + VerityBridge_ContentBool(C.Configured);
	S = S + "|verified=" + VerityBridge_ContentBool(C.Verified);
	S = S + "|isMock=" + VerityBridge_ContentBool(C.IsMock);
	S = S + "|status=" + VerityBridge_ContentEsc(C.StatusText);
	S = S + "|credentialReference=" + C.CredentialReference;
	S = S + "|credentialLocation=" + C.CredentialLocation;
	S = S + "|endpoint=" + C.Endpoint;
	S = S + "|models=" + Models;
	Return S;
EndFunction

Function VerityBridge_Content_QuickSlop(Topic, FormatCode, Language) Export
	If TypeOf(Topic) <> Type("String") Then
		Topic = "";
	EndIf;
	If TypeOf(FormatCode) <> Type("String") Then
		FormatCode = "";
	EndIf;
	If TypeOf(Language) <> Type("String") Then
		Language = "Auto";
	EndIf;
	R = VerityContentStudioService.QuickSlop(Topic, FormatCode, Language);
	Return VerityBridge_ContentResult(R);
EndFunction

Function VerityBridge_Content_QuickSlopStudio(Topic, FormatCode, Language, IncludeImage, VariationSeed = 0, ConfirmPaid = True) Export
	If TypeOf(Topic) <> Type("String") Then
		Topic = "";
	EndIf;
	If TypeOf(FormatCode) <> Type("String") Then
		FormatCode = "";
	EndIf;
	If TypeOf(Language) <> Type("String") Then
		Language = "Auto";
	EndIf;
	Seed = 0;
	If TypeOf(VariationSeed) = Type("Number") Then
		Seed = Int(VariationSeed);
	EndIf;
	R = VerityContentStudioService.QuickSlopStudio(Topic, FormatCode, Language, IncludeImage, Seed, ConfirmPaid);
	S = VerityBridge_ContentResult(R);
	Try
		S = S + "|textContentId=" + VerityBridge_ContentEsc(R.TextContentId);
	Except
		S = S + "|textContentId=";
	EndTry;
	Try
		S = S + "|imageContentId=" + VerityBridge_ContentEsc(R.ImageContentId);
	Except
		S = S + "|imageContentId=";
	EndTry;
	Try
		S = S + "|imageProvider=" + VerityBridge_ContentEsc(R.ImageProvider);
	Except
		S = S + "|imageProvider=";
	EndTry;
	Try
		S = S + "|imageClassification=" + VerityBridge_ContentEsc(R.ImageClassification);
	Except
		S = S + "|imageClassification=";
	EndTry;
	Try
		S = S + "|imageErrorCode=" + VerityBridge_ContentEsc(R.ImageErrorCode);
	Except
		S = S + "|imageErrorCode=";
	EndTry;
	Try
		S = S + "|caption=" + VerityBridge_ContentEsc(R.Caption);
	Except
		S = S + "|caption=";
	EndTry;
	Try
		S = S + "|visualPrompt=" + VerityBridge_ContentEsc(R.VisualPrompt);
	Except
		S = S + "|visualPrompt=";
	EndTry;
	Return S;
EndFunction

Function VerityBridge_Content_RandomChaos(SeedValue = 0, IncludeImage = False) Export
	Seed = 0;
	If TypeOf(SeedValue) = Type("Number") Then
		Seed = Int(SeedValue);
	EndIf;
	R = VerityContentStudioService.RandomChaos(Seed, IncludeImage);
	S = VerityBridge_ContentResult(R);
	Try
		S = S + "|chaosMode=" + VerityBridge_ContentEsc(R.ChaosMode);
	Except
		S = S + "|chaosMode=";
	EndTry;
	Try
		S = S + "|chaosTopic=" + VerityBridge_ContentEsc(R.ChaosTopic);
	Except
		S = S + "|chaosTopic=";
	EndTry;
	Try
		S = S + "|caption=" + VerityBridge_ContentEsc(R.Caption);
	Except
		S = S + "|caption=";
	EndTry;
	Try
		S = S + "|imageContentId=" + VerityBridge_ContentEsc(R.ImageContentId);
	Except
		S = S + "|imageContentId=";
	EndTry;
	Return S;
EndFunction

Function VerityBridge_Content_Meme(Topic, TopText, BottomText, Language) Export
	If TypeOf(Topic) <> Type("String") Then
		Topic = "";
	EndIf;
	If TypeOf(TopText) <> Type("String") Then
		TopText = "";
	EndIf;
	If TypeOf(BottomText) <> Type("String") Then
		BottomText = "";
	EndIf;
	If TypeOf(Language) <> Type("String") Then
		Language = "Auto";
	EndIf;
	R = VerityContentStudioService.MemeFactory(Topic, TopText, BottomText, Language);
	Return VerityBridge_ContentResult(R);
EndFunction

Function VerityBridge_Content_Social(Platform, Topic, Tone, Count, Language) Export
	If TypeOf(Platform) <> Type("String") Then
		Platform = "";
	EndIf;
	If TypeOf(Topic) <> Type("String") Then
		Topic = "";
	EndIf;
	If TypeOf(Tone) <> Type("String") Then
		Tone = "";
	EndIf;
	If TypeOf(Language) <> Type("String") Then
		Language = "Auto";
	EndIf;
	CountText = "";
	If Count <> Undefined Then
		CountText = String(Count);
	EndIf;
	R = VerityContentStudioService.SocialMediaFactory(Platform, Topic, Tone, CountText, Language);
	Return VerityBridge_ContentResult(R);
EndFunction

Function VerityBridge_Content_Character(CharacterName, Traits, Setting, Language) Export
	If TypeOf(CharacterName) <> Type("String") Then
		CharacterName = "";
	EndIf;
	If TypeOf(Traits) <> Type("String") Then
		Traits = "";
	EndIf;
	If TypeOf(Setting) <> Type("String") Then
		Setting = "";
	EndIf;
	If TypeOf(Language) <> Type("String") Then
		Language = "Auto";
	EndIf;
	R = VerityContentStudioService.CharacterStudio(CharacterName, Traits, Setting, Language);
	Return VerityBridge_ContentResult(R);
EndFunction

Function VerityBridge_Content_Story(Genre, Hero, Premise, Length, Language) Export
	If TypeOf(Genre) <> Type("String") Then
		Genre = "";
	EndIf;
	If TypeOf(Hero) <> Type("String") Then
		Hero = "";
	EndIf;
	If TypeOf(Premise) <> Type("String") Then
		Premise = "";
	EndIf;
	If TypeOf(Length) <> Type("String") Then
		Length = "";
	EndIf;
	If TypeOf(Language) <> Type("String") Then
		Language = "Auto";
	EndIf;
	R = VerityContentStudioService.StoryGenerator(Genre, Hero, Premise, Length, Language);
	Return VerityBridge_ContentResult(R);
EndFunction

Function VerityBridge_Content_GenerateImage(Prompt, ProviderCode, ModelCode, SizeCode, ConfirmPaid = True, AllowDuplicate = False) Export
	If TypeOf(Prompt) <> Type("String") Then
		Prompt = "";
	EndIf;
	If TypeOf(ProviderCode) <> Type("String") Then
		ProviderCode = "";
	EndIf;
	If TypeOf(ModelCode) <> Type("String") Then
		ModelCode = "";
	EndIf;
	If TypeOf(SizeCode) <> Type("String") Then
		SizeCode = "";
	EndIf;
	R = VerityContentStudioService.GenerateImageContent(Prompt, ProviderCode, ModelCode, SizeCode, 0, 0, ConfirmPaid, AllowDuplicate);
	Return VerityBridge_ContentResult(R);
EndFunction

Function VerityBridge_Content_List(Query, Category, FavoritesOnly) Export
	If TypeOf(Query) <> Type("String") Then
		Query = "";
	EndIf;
	If TypeOf(Category) <> Type("String") Then
		Category = "";
	EndIf;
	Fav = False;
	If TypeOf(FavoritesOnly) = Type("Boolean") Then
		Fav = FavoritesOnly;
	EndIf;
	Return VerityContentStudioService.ListText(Query, Category, Fav);
EndFunction

Function VerityBridge_Content_LibraryCount(Query, Category, FavoritesOnly) Export
	If TypeOf(Query) <> Type("String") Then
		Query = "";
	EndIf;
	If TypeOf(Category) <> Type("String") Then
		Category = "";
	EndIf;
	Fav = False;
	If TypeOf(FavoritesOnly) = Type("Boolean") Then
		Fav = FavoritesOnly;
	EndIf;
	Return VerityBridge_ContentNum(VerityContentStudioCore.SearchRecords(Query, Category, Fav).Count());
EndFunction

Function VerityBridge_Content_PreviewByNumber(NumberValue) Export
	If TypeOf(NumberValue) = Type("String") Then
		NumberValue = Number(NumberValue);
	EndIf;
	R = VerityContentStudioService.PreviewByNumber(NumberValue);
	Return VerityBridge_ContentResult(R);
EndFunction

Function VerityBridge_Content_PreviewById(Id) Export
	If TypeOf(Id) <> Type("String") Then
		Id = "";
	EndIf;
	R = VerityContentStudioService.PreviewById(Id);
	Return VerityBridge_ContentResult(R);
EndFunction

Function VerityBridge_Content_ToggleFavorite(Id) Export
	If TypeOf(Id) <> Type("String") Then
		Id = "";
	EndIf;
	R = VerityContentStudioService.ToggleFavorite(Id);
	Return VerityBridge_ContentResult(R);
EndFunction

Function VerityBridge_Content_Regenerate(Id, Mode = "") Export
	If TypeOf(Id) <> Type("String") Then
		Id = "";
	EndIf;
	If TypeOf(Mode) <> Type("String") Then
		Mode = "";
	EndIf;
	R = VerityContentStudioService.Regenerate(Id, Mode);
	Return VerityBridge_ContentResult(R);
EndFunction

Function VerityBridge_Content_Delete(Id) Export
	If TypeOf(Id) <> Type("String") Then
		Id = "";
	EndIf;
	R = VerityContentStudioService.DeleteContent(Id);
	Return VerityBridge_ContentResult(R);
EndFunction

Function VerityBridge_Content_DeletePack(Id) Export
	If TypeOf(Id) <> Type("String") Then
		Id = "";
	EndIf;
	Return VerityBridge_ContentResult(VerityContentStudioService.DeletePack(Id));
EndFunction

Function VerityBridge_Content_ExportPack(Id) Export
	If TypeOf(Id) <> Type("String") Then
		Id = "";
	EndIf;
	Return VerityBridge_ContentResult(VerityContentStudioService.ExportPackZip(Id));
EndFunction

Function VerityBridge_Content_Base64Byte(Base64Text, Index) Export
	If TypeOf(Base64Text) <> Type("String") Then Base64Text = ""; EndIf;
	Return VerityImageProviderServer.Base64Byte(Base64Text, Index);
EndFunction

Function VerityBridge_Content_ValidateImage(Base64Text, ExpectedFormat) Export
	If TypeOf(Base64Text) <> Type("String") Then Base64Text = ""; EndIf;
	If TypeOf(ExpectedFormat) <> Type("String") Then ExpectedFormat = ""; EndIf;
	V = VerityImageProviderServer.ValidateImageBase64(Base64Text, ExpectedFormat);
	Return "ok=" + VerityBridge_ContentBool(V.Ok) + "|errorCode=" + VerityBridge_ContentEsc(V.ErrorCode)
		+ "|format=" + V.Format + "|mime=" + V.Mime + "|width=" + String(V.Width) + "|height=" + String(V.Height) + "|bytes=" + String(V.Bytes);
EndFunction

Function VerityBridge_Content_Export(Id, FormatCode) Export
	If TypeOf(Id) <> Type("String") Then
		Id = "";
	EndIf;
	If TypeOf(FormatCode) <> Type("String") Then
		FormatCode = "";
	EndIf;
	R = VerityContentStudioService.ExportContent(Id, FormatCode);
	Return VerityBridge_ContentResult(R);
EndFunction

Function VerityBridge_Content_GetSettings() Export
	S = VerityContentStudioCore.LoadSettings();
	Out = "imageProvider=" + S.ImageProvider;
	Out = Out + "|imageModel=" + S.ImageModel;
	Out = Out + "|imageSize=" + S.ImageSize;
	Out = Out + "|timeoutSeconds=" + String(S.TimeoutSeconds);
	Out = Out + "|maxAttempts=" + String(S.MaxAttempts);
	Out = Out + "|maxBatch=" + String(S.MaxBatch);
	Out = Out + "|costLimitUnits=" + String(S.CostLimitUnits);
	Out = Out + "|exportDirectory=" + VerityBridge_ContentEsc(S.ExportDirectory);
	Out = Out + "|imageQuality=" + VerityBridge_ContentEsc(S.ImageQuality);
	Out = Out + "|imageStyle=" + VerityBridge_ContentEsc(S.ImageStyle);
	Out = Out + "|cancelRequested=" + VerityBridge_ContentBool(S.CancelRequested);
	Return Out;
EndFunction

Function VerityBridge_Content_SaveSettings(ProviderCode, ModelCode, SizeCode, TimeoutSeconds, MaxAttempts, MaxBatch, CostLimit, ExportDirectory = "", Quality = "", Style = "") Export
	If TypeOf(ProviderCode) <> Type("String") Then
		ProviderCode = "";
	EndIf;
	If TypeOf(ModelCode) <> Type("String") Then
		ModelCode = "";
	EndIf;
	If TypeOf(SizeCode) <> Type("String") Then
		SizeCode = "";
	EndIf;
	S = VerityContentStudioCore.SaveSettings(ProviderCode, ModelCode, SizeCode, TimeoutSeconds, MaxAttempts, MaxBatch, CostLimit, ExportDirectory, Quality, Style);
	Out = "imageProvider=" + S.ImageProvider;
	Out = Out + "|imageModel=" + S.ImageModel;
	Out = Out + "|imageSize=" + S.ImageSize;
	Out = Out + "|timeoutSeconds=" + String(S.TimeoutSeconds);
	Out = Out + "|maxAttempts=" + String(S.MaxAttempts);
	Out = Out + "|maxBatch=" + String(S.MaxBatch);
	Out = Out + "|costLimitUnits=" + String(S.CostLimitUnits);
	Return Out;
EndFunction

Function VerityBridge_Content_Usage() Export
	U = VerityContentStudioCore.UsageSummary();
	Return "items=" + VerityBridge_ContentNum(U.Items) + "|usageUnits=" + VerityBridge_ContentNum(U.UsageUnits);
EndFunction

Function VerityBridge_Content_Cancel() Export
	Return VerityContentStudioService.CancelActiveGeneration();
EndFunction

Function VerityBridge_Content_ResetCancel() Export
	Return VerityContentStudioService.ResetCancellation();
EndFunction

Function VerityBridge_Content_Migration() Export
	Return VerityContentStudioCore.MigrationStatus();
EndFunction

Function VerityBridge_Content_Mascot(Expression) Export
	If TypeOf(Expression) <> Type("String") Then
		Expression = "";
	EndIf;
	Out = "input=" + VerityBridge_ContentEsc(Expression);
	Out = Out + "|normalized=" + VerityBridge_ContentEsc(VerityMascotCatalog.NormalizeExpression(Expression));
	Out = Out + "|description=" + VerityBridge_ContentEsc(VerityMascotCatalog.Description(Expression));
	Out = Out + "|compliance=" + VerityBridge_ContentEsc(VerityMascotCatalog.ComplianceSummary());
	Return Out;
EndFunction

Function VerityBridge_Content_ExpressionNames() Export
	Names = VerityMascotCatalog.ExpressionNames();
	idx = 0;
	S = "";
	While idx < Names.Count() Do
		If idx > 0 Then
			S = S + ",";
		EndIf;
		S = S + Names[idx];
		idx = idx + 1;
	EndDo;
	Return S;
EndFunction

#endregion
#region Stage061Bridge

Function VerityBridge_ContentStudioExtras(R) Export
	S = VerityBridge_ContentResult(R);
	Try
		S = S + "|caption=" + VerityBridge_ContentEsc(R.Caption);
	Except
		S = S + "|caption=";
	EndTry;
	Try
		S = S + "|visualPrompt=" + VerityBridge_ContentEsc(R.VisualPrompt);
	Except
		S = S + "|visualPrompt=";
	EndTry;
	Try
		S = S + "|imageContentId=" + VerityBridge_ContentEsc(R.ImageContentId);
	Except
		S = S + "|imageContentId=";
	EndTry;
	Try
		S = S + "|imageErrorCode=" + VerityBridge_ContentEsc(R.ImageErrorCode);
	Except
		S = S + "|imageErrorCode=";
	EndTry;
	Try
		S = S + "|imageClassification=" + VerityBridge_ContentEsc(R.ImageClassification);
	Except
		S = S + "|imageClassification=";
	EndTry;
	Try
		S = S + "|chaosMode=" + VerityBridge_ContentEsc(R.ChaosMode);
	Except
		S = S + "|chaosMode=";
	EndTry;
	Try
		S = S + "|chaosSeed=" + VerityBridge_ContentEsc(R.ChaosSeed);
	Except
		S = S + "|chaosSeed=";
	EndTry;
	Return S;
EndFunction

Function VerityBridge_Content_MemeStudio(Topic, Style, TopText, BottomText, Language, VariationSeed = 0, IncludeImage = False, ConfirmPaid = False) Export
	Seed = 0;
	If TypeOf(VariationSeed) = Type("Number") Then Seed = Int(VariationSeed); EndIf;
	R = VerityContentStudioService.MemeStudio(Topic, Style, TopText, BottomText, Language, Seed, IncludeImage, ConfirmPaid);
	Return VerityBridge_ContentStudioExtras(R);
EndFunction

Function VerityBridge_Content_SocialStudio(Platform, Topic, Tone, Count, IncludeImage = False, ConfirmPaid = False, Language = "Auto") Export
	R = VerityContentStudioService.SocialStudio(Platform, Topic, Tone, Count, IncludeImage, ConfirmPaid, Language);
	Return VerityBridge_ContentStudioExtras(R);
EndFunction

Function VerityBridge_Content_CharacterProfile(Name, Appearance, Personality, VisualStyle, Setting, VariationKind = "portrait", IncludeImage = False, ConfirmPaid = False, Language = "Auto", VariationSeed = 0) Export
	Seed = 0;
	If TypeOf(VariationSeed) = Type("Number") Then Seed = Int(VariationSeed); EndIf;
	R = VerityContentStudioService.CharacterProfileStudio(Name, Appearance, Personality, VisualStyle, Setting, VariationKind, IncludeImage, ConfirmPaid, Language, Seed);
	Return VerityBridge_ContentStudioExtras(R);
EndFunction

Function VerityBridge_Content_CharacterVariation(ProfileId, VariationKind = "portrait", IncludeImage = False, ConfirmPaid = False) Export
	R = VerityContentStudioService.CharacterVariation(ProfileId, VariationKind, IncludeImage, ConfirmPaid);
	Return VerityBridge_ContentStudioExtras(R);
EndFunction

Function VerityBridge_Content_StoryStudio(Idea, Characters, Setting, Tone, Length, SceneCount, IllustrateScenes = False, ConfirmPaid = False, Language = "Auto") Export
	R = VerityContentStudioService.StoryStudio(Idea, Characters, Setting, Tone, Length, SceneCount, IllustrateScenes, ConfirmPaid, Language);
	Return VerityBridge_ContentStudioExtras(R);
EndFunction

Function VerityBridge_Content_RandomChaosStudio(SeedValue = 0, IncludeImage = False, ConfirmPaid = False, Variations = 1, Reroll = "") Export
	Seed = 0;
	If TypeOf(SeedValue) = Type("Number") Then Seed = Int(SeedValue); EndIf;
	Count = 1;
	If TypeOf(Variations) = Type("Number") Then Count = Int(Variations); EndIf;
	R = VerityContentStudioService.RandomChaosStudio(Seed, IncludeImage, ConfirmPaid, Count, Reroll);
	Return VerityBridge_ContentStudioExtras(R);
EndFunction

Function VerityBridge_Content_VeritySuggestion(Workspace, SeedValue = 0) Export
	Seed = 0;
	If TypeOf(SeedValue) = Type("Number") Then Seed = Int(SeedValue); EndIf;
	R = VerityContentStudioService.VerityStudioSuggestion(Workspace, Seed);
	Return VerityBridge_ContentStudioExtras(R);
EndFunction

#endregion