extends Node
## Google Play ile jeton satın alma (GodotGooglePlayBilling 3.3.0, derlemede eklenir).
## Paket yalnız Play Console'da ürünü açıksa mağazada görünür. Jeton, satın alma
## Google'da "tüketildi" onayı alınca verilir; yarıda kalanlar açılışta/dönüşte tamamlanır.

signal products_changed
signal granted(product_id: String)
signal notice(text: String)

const PLUGIN := "GodotGooglePlayBilling"
const OK := 0
const USER_CANCELED := 1
const ITEM_ALREADY_OWNED := 7
const PURCHASED := 1
const PENDING := 2

var prices: Dictionary = {}       # ürün kimliği -> Play'in biçimli fiyatı
var _ids: PackedStringArray = []
var _api: Object = null
var _consuming: Dictionary = {}   # purchase_token -> ürün kimliği


func start(ids: PackedStringArray, api: Object = null) -> void:
	_ids = ids
	_api = api
	if _api == null and Engine.has_singleton(PLUGIN):
		_api = Engine.get_singleton(PLUGIN)
	if _api == null:
		return
	_api.connect("connected", _on_connected)
	_api.connect("query_product_details_response", _on_products)
	_api.connect("query_purchases_response", _on_purchases)
	_api.connect("on_purchase_updated", _on_purchase_updated)
	_api.connect("consume_purchase_response", _on_consumed)
	_api.initPlugin()
	_api.startConnection()


func buy(product_id: String) -> void:
	if _api == null or not prices.has(product_id):
		return
	var r: Dictionary = _api.purchase(product_id, "", "", false)
	var code: int = int(r.get("response_code", OK))
	if code == ITEM_ALREADY_OWNED:
		_api.queryPurchases("inapp", false)
	elif code != OK and code != USER_CANCELED:
		notice.emit("Satın alma tamamlanamadı.")


func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_RESUMED and _api != null and _api.isReady():
		_api.queryPurchases("inapp", false)
		if prices.is_empty():
			_api.queryProductDetails(_ids, "inapp")


func _on_connected() -> void:
	_api.queryProductDetails(_ids, "inapp")
	_api.queryPurchases("inapp", false)


func _on_products(r: Dictionary) -> void:
	if int(r.get("response_code", -1)) != OK:
		return
	for d in r.get("product_details", []):
		var offers = d.get("one_time_purchase_offer_details_list")
		if offers != null and offers.size() > 0:
			prices[String(d["product_id"])] = String(offers[0]["formatted_price"])
	products_changed.emit()


func _on_purchases(r: Dictionary) -> void:
	if int(r.get("response_code", -1)) == OK:
		_handle(r.get("purchases", []))


func _on_purchase_updated(r: Dictionary) -> void:
	var code: int = int(r.get("response_code", -1))
	if code == OK:
		_handle(r.get("purchases", []))
	elif code == ITEM_ALREADY_OWNED:
		_api.queryPurchases("inapp", false)
	elif code != USER_CANCELED:
		notice.emit("Satın alma tamamlanamadı.")


func _handle(purchases: Array) -> void:
	for p in purchases:
		var state: int = int(p.get("purchase_state", 0))
		if state == PENDING:
			notice.emit("Ödeme onay bekliyor. Onaylanınca jetonlar eklenecek.")
			continue
		var token: String = String(p.get("purchase_token", ""))
		var ids = p.get("product_ids", [])
		if state != PURCHASED or token == "" or ids.size() == 0 or _consuming.has(token):
			continue
		if not _ids.has(String(ids[0])):
			continue
		_consuming[token] = String(ids[0])
		_api.consumePurchase(token)


func _on_consumed(r: Dictionary) -> void:
	var token: String = String(r.get("token", ""))
	if not _consuming.has(token):
		return
	var id: String = _consuming[token]
	_consuming.erase(token)   # başarısızsa sonraki sorguda yeniden denenir
	if int(r.get("response_code", -1)) == OK:
		granted.emit(id)
