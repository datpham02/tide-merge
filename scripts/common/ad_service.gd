class_name AdService
extends RefCounted
## M1 ad-service stub (AGENTS.md product rule 2; m1-design.md section 9).
## There is no ad SDK in M1. Nothing calls this class in M1; it exists so the
## M2 rewarded-ad interface has a home. `is_ad_available()` is always false,
## so no screen ever shows an ad button.


func is_ad_available() -> bool:
	return false
