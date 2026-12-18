class_name OnboardingValle
extends RefCounted

## Módulo desacoplado de onboarding progresivo y guía diegética (v4.0.0 · P1).
## Calcula el paso exacto del jugador nuevo (1..5 -> 0 completado), devuelve el mensaje
## localizado (ES/EN) y sugiere qué botón del HUD resaltar suavemente.


static func paso_actual(d: Dictionary) -> int:
	var inv: Dictionary = d.get("inv", {})
	var parcelas: Array = d.get("parcelas", [])
	var hay_siembra: bool = false
	for p in parcelas:
		if int((p as Dictionary).get("fin", 0)) > 0:
			hay_siembra = true
			break
	var tiene_edificio := func(eid: String) -> bool:
		for e in d.get("edificios_extra", []):
			if str((e as Dictionary).get("id", "")) == eid:
				return true
		return false

	if bool(d.get("pedido", true)):
		if int(inv.get("harina", 0)) >= 2 or int(d.get("molino_orden", {}).get("fin", 0)) > 0:
			return 3
		var p0_libre: bool = parcelas.is_empty() or str((parcelas[0] as Dictionary).get("estado", "libre")) == "libre"
		if bool(d.get("tutorial", false)) and p0_libre:
			return 1
		return 2
	if not tiene_edificio.call("gallinero"):
		return 4
	if not bool(d.get("entregas", {}).get("club_huevos", false)):
		return 5
	return 0


static func texto_guia(d: Dictionary) -> String:
	match paso_actual(d):
		1:
			return IdiomaValle.t("GUIA_PASO_1", "Guía 1/5 · Sembrá tu primer trigo en Parcela 1 (cosecha rápida de 30 s).")
		2:
			return IdiomaValle.t("GUIA_PASO_2", "Guía 2/5 · Muele 4 trigos en el Molino compartido para obtener 2 harinas.")
		3:
			return IdiomaValle.t("GUIA_PASO_3", "Guía 3/5 · Entregá las 2 harinas al Club de Productores (+$R 24) y conocé al vecindario.")
		4:
			return IdiomaValle.t("GUIA_PASO_4", "Guía 4/5 · Construí el Gallinero ($R 70) desde Taller (T) o explorá el Mapa regional (M).")
		5:
			return IdiomaValle.t("GUIA_PASO_5", "Guía 5/5 · Iniciá postura de huevos, delegá en Luz o probá Eventos (E) y Bolsa D2 (B).")
		_:
			return ""


static func boton_recomendado(d: Dictionary) -> String:
	match paso_actual(d):
		1:
			return "sembrar"
		2:
			return "moler"
		3:
			return "entregar"
		4:
			return "taller"
		5:
			return "eventos"
		_:
			return ""


static func etapa_jugador(d: Dictionary) -> String:
	var paso: int = paso_actual(d)
	if paso > 0 and paso <= 3:
		return "inicial"
	if paso == 4 or paso == 5:
		return "expansion"
	return "libre"
