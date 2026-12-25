extends RefCounted

## An application let go while everything else goes on: what it built freed a
## share of a frame at a time, then the node itself (chime_app.gd, let_go).
##
## gd-chime. MIT licensed; see the LICENCE file at the root of this folder.
##
## LEAVING THE TREE FREES EVERYTHING AN APP BUILT IN ONE FRAME, and on a slow
## machine a big app's one frame is long: 4491 nodes of one screen took 175 ms
## to free, the whole app about 300 ms (measured on a software-drawn desk, 23
## Nov). Taken down here, nothing freed in one go holds more than BOUND nodes,
## and each frame frees until its share is spent.
##
## THE FRAME IT IS LET GO IN IS ONE OF THOSE FRAMES: nothing done then grows
## with what the app built. Cutting every node's wires there and taking a
## screen out of the tree whole cost 33 to 46 ms of that frame for a game's
## 2458 nodes, about half of freeing the app whole (measured on the cloud's
## desk, 23 Dec). So its bells are silenced instead (belfry.gd, silence), in
## one step, and the walk that orders the freeing and the freeing itself each
## go a share of a frame at a time, from the next frame on.
##
## NOTHING IT BUILT HEARS A BELL AGAIN from the moment it is let go: the app's
## bells are its own, and silenced they sound nowhere. A model following where
## the reader is would otherwise be told of every place leaving and read a
## screen half gone, as a frame's freeing never let it. Each node's wires are
## cut as the walk passes it, under the same share, so the record of them
## never goes all at once with the app's chimes.
##
## THE ORDER IS LEAVING'S: the pieces built, newest first, so what was built
## over a model goes before the model it tells; within a piece, the deepest
## first, so a node is freed once what stands under it is gone or small.
## EACH PART LEAVES THE TREE AS IT IS FREED, its holder still in it: a plan
## holding it stands still once the bells are silenced (planned.gd), where
## asked again with its pieces half gone it cost 394 ms in one frame of a
## game's card; a line places what is left of its parts again, one line's
## layout a frame. The app's pool is stopped first, its running tasks waited
## out, as leaving does, and stays with the app, which stops it again as it
## leaves.
##
## The app is expected hidden and stopped by whoever lets it go: it is not
## drawn or laid out the frames it is taken down, so nothing is drawn half gone.
##
## AN APP FREED BY WHAT HOLDS IT while it is taken down - its host freed with
## it - is taken down no further: each frame it goes on from begins by asking
## whether the app is still there, and where it is not, the take-down ends and
## holds nothing of it. Gone on, it would walk and free what is freed already;
## held, the app's chimes and all they reach would outlive it, said leaked as
## the engine ends (T-894).

## The most nodes freed in one go: about 10 ms of freeing on that slow machine.
const BOUND := 250


## `app`, with the pieces it built under `canvas`, its pool `jobs` and its `chimes`: silenced now, then ordered and
## freed `budget_msec` of a frame at a time, and freed itself.
static func over_frames(app: Node, canvas: Node, jobs: Node, chimes: RefCounted, budget_msec: float) -> void:
	jobs.stop()
	chimes.silence()
	var tree := app.get_tree()
	var built := canvas.get_children().filter(func(piece: Node) -> bool: return piece != jobs)
	built.reverse()
	var order: Array[Node] = []
	var piece := 0
	# each node being walked, deepest last: [the node, its children newest first, the next of them, where its parts begin in order, the nodes it holds]
	var walking: Array = []
	await tree.process_frame
	# freed with what held it meanwhile: nothing of it is left to take down
	if not is_instance_valid(app):
		return
	# a frame at a time: the walk taken on until the frame's share is spent
	while piece < built.size() or not walking.is_empty():
		var began := Time.get_ticks_usec()
		var stepped := false
		# each step while the share lasts, one at least: the next piece begun, into the next child of the deepest node, or that node put in order
		while (piece < built.size() or not walking.is_empty()) and (not stepped or Time.get_ticks_usec() - began < budget_msec * 1000.0):
			stepped = true
			if walking.is_empty():
				walking.append(_entered(built[piece], order, chimes))
				piece += 1
				continue
			var at: Array = walking.back()
			if at[2] < at[1].size():
				at[2] += 1
				walking.append(_entered(at[1][at[2] - 1], order, chimes))
				continue
			walking.pop_back()
			# small enough to go in one: what was put in order under it is dropped, as freeing it frees them
			if at[4] <= BOUND:
				order.resize(at[3])
			order.append(at[0])
			if not walking.is_empty():
				walking.back()[4] += at[4]
		await tree.process_frame
		# freed with what held it meanwhile: nothing of it is left to take down
		if not is_instance_valid(app):
			return
	var next := 0
	# a frame at a time: parts freed in order until the frame's share is spent
	while next < order.size():
		var began := Time.get_ticks_usec()
		var first := next
		# each part in turn while the share lasts, one at least; one freed by another part as it went is already gone
		while next < order.size() and (next == first or Time.get_ticks_usec() - began < budget_msec * 1000.0):
			if is_instance_valid(order[next]):
				order[next].free()
			next += 1
		await tree.process_frame
		# freed with what held it meanwhile: nothing of it is left to take down
		if not is_instance_valid(app):
			return
	app.queue_free()


## `node` as the walk enters it, cut from `chimes`: its children newest first, none of them walked yet, its parts to
## begin in `order` where it stands now, and itself the one node it holds so far.
static func _entered(node: Node, order: Array[Node], chimes: RefCounted) -> Array:
	chimes.stop_all(node)
	var under := node.get_children()
	under.reverse()
	return [node, under, 0, order.size(), 1]
