#region Startup

// Server-side initialisation of tenant-neutral defaults.
// Called from ManagedApplicationModule.OnStart, which runs in the thin-client
// context where the Constants manager is not available.

Procedure InitializeDefaults() Export

	Try
		If Constants.AppTitle.Get() = "" Then
			Constants.AppTitle.Set("VERITY ALISA AI");
		EndIf;
	Except
		// Metadata not yet applied to the database
	EndTry;

	Try
		If Constants.BrandLockup.Get() = "" Then
			Constants.BrandLockup.Set("VERITY ALISA AI - B2B SAAS STARTUP");
		EndIf;
	Except
		// Metadata not yet applied to the database
	EndTry;

	Try
		If Constants.UIThemeMode.Get() = "" Then
			Constants.UIThemeMode.Set("Brainrot");
		EndIf;
	Except
		// Metadata not yet applied to the database
	EndTry;

EndProcedure

#endregion
