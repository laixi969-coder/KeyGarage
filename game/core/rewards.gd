extends RefCounted

static func earn(p,key,coins=5):
	if p.awards.has(key): return false
	p.awards[key]=int(Time.get_unix_time_from_system())
	p.coins+=coins
	return true
