extends RefCounted
## Google Play ödeme eklentisinin sahtesi (yalnız otomatik test).
signal connected
signal query_product_details_response(r: Dictionary)
signal query_purchases_response(r: Dictionary)
signal on_purchase_updated(r: Dictionary)
signal consume_purchase_response(r: Dictionary)

var consumed: Array = []
var open_purchases: Array = []

func initPlugin() -> void:
	pass

func isReady() -> bool:
	return true

func startConnection() -> void:
	connected.emit()

func queryProductDetails(_ids, _type) -> void:
	query_product_details_response.emit({"response_code": 0, "product_details": [
		{"product_id": "jeton_300", "one_time_purchase_offer_details_list": [{"formatted_price": "₺29,99"}]}]})

func queryPurchases(_type, _susp) -> void:
	query_purchases_response.emit({"response_code": 0, "purchases": open_purchases})

func purchase(_id, _o, _f, _p) -> Dictionary:
	return {"response_code": 0}

func consumePurchase(token: String) -> void:
	consumed.append(token)

func finish(token: String, code: int) -> void:
	consume_purchase_response.emit({"response_code": code, "token": token})
