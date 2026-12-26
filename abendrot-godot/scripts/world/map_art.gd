class_name MapArt
extends RefCounted
## 小地圖底圖：小地圖、戰術地圖、出擊頁的地點地圖共用。照舊版畫上樹籬與大型物件（tools/bake_minimap.gd 預先做好 minimap.png）；
## 沒有預先做好的地圖就只用地表顏色。北邊朝上、東邊在右（世界的 -x）。

static func texture(map_key: String, t: TerrainData) -> ImageTexture:
	var path := "res://assets/maps/%s/minimap.png" % map_key
	if not ResourceLoader.exists(path):
		return ground(t)
	var img := (load(path) as Texture2D).get_image()
	img.convert(Image.FORMAT_RGB8)
	img.flip_x()                                   # minimap.png 照世界座標畫（左邊是 -x），地圖上東邊要在右
	return ImageTexture.create_from_image(img)

## 只有地表顏色（戰術地圖用；舊版的戰術地圖也沒有畫樹籬）
static func ground(t: TerrainData) -> ImageTexture:
	var img: Image = t.ground.duplicate()
	img.convert(Image.FORMAT_RGB8)                 # 地表底圖的透明度是地表種類，畫小地圖時不要
	img.flip_y()                                   # 底圖第一列是南邊；小地圖北邊朝上
	img.flip_x()                                   # 底圖第一欄是 -x，也就是東邊
	return ImageTexture.create_from_image(img)
