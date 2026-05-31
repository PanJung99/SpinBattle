extends Node

signal rewarded_ad_completed(placement_id: String)
signal rewarded_ad_failed(placement_id: String)

var use_mock_ads: bool = true


func show_rewarded_ad(placement_id: String) -> bool:
	if use_mock_ads:
		rewarded_ad_completed.emit(placement_id)
		return true

	rewarded_ad_failed.emit(placement_id)
	return false
