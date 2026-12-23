extends RefCounted
## lighthouse_chess_rules：象棋残局「兵镇九宫 · 车沉底线」纯规则引擎（RefCounted 静态函数，不依赖 autoload / 节点）。
## 坐标 f=0..8 从左到右，r=0..9 从上到下（0=黑方底线，9=红方底线）。
## 棋子：红 K 帅 / R 车 / P 兵；黑 k 将 / a 士。
## 仅实现本残局所需规则：帅将宫内一步、车直线不越子、红兵前进/过河横走、黑士斜走一步；将帅不可照面。

const RED_KING := "K"
const RED_ROOK := "R"
const RED_PAWN := "P"
const BLACK_KING := "k"
const BLACK_ADVISOR := "a"

const RED_PIECES: Array[String] = [RED_KING, RED_ROOK, RED_PAWN]
const _DIRS: Array[Vector2i] = [Vector2i(-1, 0), Vector2i(1, 0), Vector2i(0, -1), Vector2i(0, 1)]
const _DIAG: Array[Vector2i] = [Vector2i(-1, -1), Vector2i(-1, 1), Vector2i(1, -1), Vector2i(1, 1)]


## 初始局面：{(0,6):R, (4,9):K, (4,2):P, (4,0):k, (3,2):a, (5,2):a}
static func initial_board() -> Dictionary:
	return {
		Vector2i(0, 6): RED_ROOK,
		Vector2i(4, 9): RED_KING,
		Vector2i(4, 2): RED_PAWN,
		Vector2i(4, 0): BLACK_KING,
		Vector2i(3, 2): BLACK_ADVISOR,
		Vector2i(5, 2): BLACK_ADVISOR,
	}


static func is_red_piece(code: String) -> bool:
	return RED_PIECES.has(code)


static func in_black_palace(f: int, r: int) -> bool:
	return f >= 3 and f <= 5 and r >= 0 and r <= 2


static func in_red_palace(f: int, r: int) -> bool:
	return f >= 3 and f <= 5 and r >= 7 and r <= 9


static func find_king(board: Dictionary, red: bool) -> Vector2i:
	var want := RED_KING if red else BLACK_KING
	for sq in board:
		if board[sq] == want:
			return sq
	return Vector2i(-1, -1)


## 黑方子力攻击（黑将照面 / 黑士斜走）：sq 是否被黑子攻击
static func attacked_by_black(board: Dictionary, sq: Vector2i) -> bool:
	var bk := find_king(board, false)
	if bk.x >= 0 and bk.x == sq.x and _line_clear(board, bk, sq):
		return true
	for from in board:
		var code: String = board[from]
		if code == BLACK_ADVISOR:
			for d in _DIAG:
				if from + d == sq:
					return true
	return false


## 红方子力攻击（红车直线 / 红兵前扑与横走 / 红帅照面）：sq 是否被红子攻击
static func attacked_by_red(board: Dictionary, sq: Vector2i) -> bool:
	var rk := find_king(board, true)
	if rk.x >= 0 and rk.x == sq.x and _line_clear(board, rk, sq):
		return true
	for from in board:
		var code: String = board[from]
		if code == RED_ROOK:
			if _rook_attacks(board, from, sq):
				return true
		elif code == RED_PAWN:
			if _pawn_attacks(from, sq):
				return true
	return false


## 红方某子的合法着法（走完后红帅不被攻击、将帅不照面）；from 非红子或无着法返回 []
static func legal_moves(board: Dictionary, from: Vector2i) -> Array:
	var code: String = board.get(from, "")
	if code.is_empty() or not is_red_piece(code):
		return []
	var out := []
	for to in _pseudo_moves(board, from, code):
		var nb := apply_move(board, from, to)
		var rk := find_king(nb, true)
		if rk.x < 0:
			continue
		if attacked_by_black(nb, rk):
			continue
		if _kings_face(nb):
			continue
		out.append(to)
	return out


## 走子返回新字典，不改入参
static func apply_move(board: Dictionary, from: Vector2i, to: Vector2i) -> Dictionary:
	var nb := board.duplicate()
	var code: String = nb.get(from, "")
	nb.erase(from)
	nb[to] = code
	return nb


static func is_black_in_check(board: Dictionary) -> bool:
	var bk := find_king(board, false)
	if bk.x < 0:
		return false
	return attacked_by_red(board, bk)


## 黑方合法应手（将 + 士），返回 Array[[from, to]]；仅用于将死判定
static func black_legal_moves(board: Dictionary) -> Array:
	var out := []
	for from in board:
		var code: String = board[from]
		if is_red_piece(code):
			continue
		for to in _pseudo_moves(board, from, code):
			var nb := apply_move(board, from, to)
			var bk := find_king(nb, false)
			if bk.x < 0:
				continue
			if attacked_by_red(nb, bk):
				continue
			if _kings_face(nb):
				continue
			out.append([from, to])
	return out


static func is_checkmate(board: Dictionary) -> bool:
	return is_black_in_check(board) and black_legal_moves(board).is_empty()


## to 属于 from 的合法着法，且走完后黑方被将死
static func is_mate_move(board: Dictionary, from: Vector2i, to: Vector2i) -> bool:
	var moves := legal_moves(board, from)
	if not moves.has(to):
		return false
	return is_checkmate(apply_move(board, from, to))


# ── 内部实现 ──────────────────────────────────────────────────

## 伪合法着法（不做走完后的合法性过滤）
static func _pseudo_moves(board: Dictionary, from: Vector2i, code: String) -> Array:
	var f := from.x
	var r := from.y
	var out := []
	match code:
		RED_KING, BLACK_KING:
			for d in _DIRS:
				var nf := f + d.x
				var nr := r + d.y
				var in_palace := in_red_palace(nf, nr) if code == RED_KING else in_black_palace(nf, nr)
				if not in_palace:
					continue
				if _target_passable(board, Vector2i(nf, nr), code):
					out.append(Vector2i(nf, nr))
		RED_ROOK:
			for d in _DIRS:
				var nf := f + d.x
				var nr := r + d.y
				while nf >= 0 and nf <= 8 and nr >= 0 and nr <= 9:
					var sq := Vector2i(nf, nr)
					var target: String = board.get(sq, "")
					if target.is_empty():
						out.append(sq)
					else:
						if is_red_piece(target) != is_red_piece(code):
							out.append(sq)
						break
					nf += d.x
					nr += d.y
		RED_PAWN:
			var forward := Vector2i(f, r - 1)
			if forward.y >= 0 and _target_passable(board, forward, code):
				out.append(forward)
			if r <= 4: # 已过河，可横走
				for d in [Vector2i(-1, 0), Vector2i(1, 0)]:
					var side := Vector2i(f + d.x, r)
					if side.x >= 0 and side.x <= 8 and _target_passable(board, side, code):
						out.append(side)
		BLACK_ADVISOR:
			for d in _DIAG:
				var nf := f + d.x
				var nr := r + d.y
				if not in_black_palace(nf, nr):
					continue
				if _target_passable(board, Vector2i(nf, nr), code):
					out.append(Vector2i(nf, nr))
	return out


## 目标格可走：空格，或对方棋子（可吃）
static func _target_passable(board: Dictionary, sq: Vector2i, code: String) -> bool:
	var target: String = board.get(sq, "")
	if target.is_empty():
		return true
	return is_red_piece(target) != is_red_piece(code)


## 两格之间（同列或同行）中间无棋子
static func _line_clear(board: Dictionary, a: Vector2i, b: Vector2i) -> bool:
	if a.x == b.x:
		var lo: int = mini(a.y, b.y) + 1
		var hi: int = maxi(a.y, b.y) - 1
		for r in range(lo, hi + 1):
			if board.has(Vector2i(a.x, r)):
				return false
		return true
	if a.y == b.y:
		var lo: int = mini(a.x, b.x) + 1
		var hi: int = maxi(a.x, b.x) - 1
		for f in range(lo, hi + 1):
			if board.has(Vector2i(f, a.y)):
				return false
		return true
	return false


## 将帅同列且中间无子 → 照面
static func _kings_face(board: Dictionary) -> bool:
	var rk := find_king(board, true)
	var bk := find_king(board, false)
	if rk.x < 0 or bk.x < 0:
		return false
	if rk.x != bk.x:
		return false
	return _line_clear(board, rk, bk)


static func _rook_attacks(board: Dictionary, from: Vector2i, sq: Vector2i) -> bool:
	if from.x != sq.x and from.y != sq.y:
		return false
	for d in _DIRS:
		var nf := from.x + d.x
		var nr := from.y + d.y
		while nf >= 0 and nf <= 8 and nr >= 0 and nr <= 9:
			var cur := Vector2i(nf, nr)
			if cur == sq:
				return true
			if board.has(cur):
				return false
			nf += d.x
			nr += d.y
	return false


static func _pawn_attacks(from: Vector2i, sq: Vector2i) -> bool:
	var f := from.x
	var r := from.y
	if sq == Vector2i(f, r - 1):
		return true
	if r <= 4 and sq == Vector2i(f - 1, r):
		return true
	if r <= 4 and sq == Vector2i(f + 1, r):
		return true
	return false
