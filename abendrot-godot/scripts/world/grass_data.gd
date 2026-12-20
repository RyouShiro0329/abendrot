class_name GrassData
extends Resource
## 草叢的資料：一叢草的模型，以及每一叢在 110 公尺見方的範圍裡的位置與顏色。由 tools/import_map.gd 產生。

@export var mesh: ArrayMesh
@export var spots := PackedVector2Array()   # 每叢的基準位置（x, z）
@export var tints := PackedByteArray()      # 每叢用第幾個顏色（0～3）
