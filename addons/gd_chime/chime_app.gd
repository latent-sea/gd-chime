extends "easel.gd"
class_name ChimeApp

const Belfry := preload("belfry.gd")
const Chimes := preload("chimes.gd")
const Driver := preload("driver.gd")
const Commands := preload("commands.gd")
const Actions := preload("actions.gd")
const Prompts := preload("prompts.gd")
const Inputs := preload("input_map.gd")
const Language := preload("language.gd")
const Motion := preload("motion.gd")
const Look := preload("look.gd")
const Shortcuts := preload("shortcuts.gd")
const Notifications := preload("notifications.gd")
const Sounds := preload("sounds.gd")
const SoundBus := preload("sound_bus.gd")
const FrameBudget := preload("frame_budget.gd")
const Jobs := preload("jobs.gd")
const Ui := preload("components/primitives/ui.gd")
const Controller := preload("controller.gd")
const Desc := preload("components/primitives/desc.gd")
const NeededSettings := preload("needed_settings.gd")
const GoBack := preload("go_back.gd")
const FirstLit := preload("first_lit.gd")
const TypedOn := preload("typed_on.gd")
const TakeDown := preload("take_down.gd")
const BuiltOverFrames := preload("built_over_frames.gd")

## An application as a node: added anywhere in a scene, it builds the whole
## application under itself, on its own easel, and takes it away when it
## leaves. The standard wiring every application does, done once.
##
## gd-chime. MIT licensed; see the LICENCE file at the root of this folder.
##
## IT IS THE ONE NAME BESIDE GdChime. An application is a script that
## `extends ChimeApp`, and a class cannot extend a name it reads through
## the facade, so this one is global: what an application may use is
## exactly what gd_chime.gd re-exports, plus this (CONSTITUTION.md).
##
## ENTERING THE TREE, it puts the look on its canvas - the ground painted
## from it, where nothing draws - makes the chimes, the driver, the door,
## the register and the prompts - the prompts registered for their own two
## commands from anywhere - and the builder over all of them, the look
## dressed for the language on once there is one (look.gd); then it asks
## for the application's description and starts it. An application extends
## this and answers five questions, each with a default: look(), the Theme
## the canvas wears; sources(), the prompts' sources; declare(actions), the
## register's actions and words (actions.gd); describe(), the description,
## where it makes its models and describes each pop-up where it is used
## (ui.gd); and probe(), the walk standing in for a reader. It never listens. The notifications (notifications.gd) are
## made before the sounds that hear one arrive; describe() notifies through
## them and draws them where its layout leaves room (notification_tray.gd).
##
## IT OWNS EXACTLY ITS OWN SUBTREE. It never writes a project setting, the
## window's stretch or base size, the clear colour or the input map: it says
## once what it relies on and is missing (needed_settings.gd), and only
## GdChime.apply_project_settings() sets them. So a game hosts one beside its
## own scenes, and two in one window, each on its own easel, never fight.
##
## ITS LIFE IS THE NODE'S. It is built as it enters the tree - over frames
## where its host asks (builds_over_msec) - and leaving takes down all it
## built, the pool's tasks waited out; nothing outside is undone. Coming
## back, or moved, it is built afresh, once. A broken description is said
## out loud and the app stands empty: it never quits the game.
##
## THE QUESTIONS MAY BE ANSWERED BY ANOTHER: `asked` is whoever answers the
## five, this node unless something stands in - the demos' main loop, a
## SceneTree whose script is the application (application.gd). Whoever
## stands in is told wired() as the pieces come up, before each question
## that needs them, and broken(faults) where the tree is broken.
##
## WHAT EVERY APPLICATION HAD A COPY OF IS A DEFAULT HERE: the frame's
## budget, measured against the display's own rate (frame_budget.gd); one job pool reading that budget (jobs.gd); one Back,
## at_root answering it at the root (go_back.gd); a first press to walk from (first_lit.gd); a letter typed given to the page's line (typed_on.gd); and the probe, begun last.

## How much of a frame the app's own work may take, and how many frames in a row decide it went over or came back.
const FRAME_SHARE := 0.9
const FRAME_RUN := 3
## The rate the budget is measured against where the display does not say its own.
const FRAME_RATE := 60.0
## How many jobs of the pool run at once, and how many wait: enough for a page of pictures painted as it is scrolled.
const JOBS_AT_ONCE := 3
const JOBS_WAITING := 64
## What may be asked for at launch: a walk in place of a reader.
const PROBE_SWITCH := "--probe"

## Whoever answers the five questions: this node, or the main loop standing in for it.
var asked: Object = self
var chimes: Chimes
var driver: Driver
var commands: Commands
var actions: Actions
var prompts: Prompts
var inputs: Inputs
var notifications: Notifications
var sound_bus: SoundBus
var sounds: Sounds
var budget: FrameBudget
var jobs: Jobs
var ui: Ui
## What Back does at the app's root, where it has nothing to go back to:
## nothing, unless the host says - asks before the game quits, say (go_back.gd).
## None by default, so a Back press can be hidden where it has nowhere to go.
var at_root: Callable = Callable()
## Asked first on Back: whether something standing over the app's screens takes it, Back then moving nothing (a
## dimmed message, which closes itself on the go-back). None takes it by default (go_back.gd).
var takes_back: Callable = func() -> bool: return false
## Built over frames, this much of each, where the host sets it before the app enters: none, built at once.
var builds_over_msec := 0.0
var _probe: RefCounted  # held while it walks: a walk waiting on a frame is dropped with whatever was holding it
var _joining: BuiltOverFrames  # what it built joining the tree, where it is built over frames


## Entering the tree, the whole application built under the canvas; leaving
## it, all of it taken down. In _notification, which every script in the
## chain is called for, where an application's own _enter_tree would
## replace the build. Nothing built here stands outside the canvas, so
## freeing what stands under it takes the models and their registrations
## with the door, the places and the pop-ups, and the bells with the chimes.
func _notification(what: int) -> void:
	if what == NOTIFICATION_EXIT_TREE:
		# what had not joined yet freed, and the pool's tasks waited out, since a task never waited brings the game down
		finish_building(false)
		jobs.stop()
		var built := canvas.get_children()
		built.reverse()
		# everything built, newest first, so what was built over a model goes before the model it tells
		for node: Node in built:
			node.free()
		_probe = null
		ui = null
		chimes = null
		return
	if what != NOTIFICATION_ENTER_TREE:
		return
	NeededSettings.report()
	canvas.theme = asked.look()
	chimes = Chimes.new(Belfry.new())
	driver = Driver.new(chimes)
	commands = Commands.new(chimes, driver)
	actions = Actions.new()
	# the notifications before the application is asked anything, so a model it makes as it declares can be given them
	notifications = Notifications.new(chimes, commands, canvas)
	commands.register(Chimes.GLOBAL, Notifications.DISMISSES, notifications)
	asked.wired(self)
	asked.declare(actions)
	prompts = Prompts.new(chimes, actions, asked.sources())
	# the prompts answer their own muting from anywhere
	commands.register(Chimes.GLOBAL, Prompts.MUTES, prompts)
	commands.register(Chimes.GLOBAL, Prompts.UNMUTES, prompts)
	# the builder before the map of inputs, which reads the register: the builder declares every pop-up's way out
	ui = Ui.new(canvas, chimes, commands, driver, prompts, actions)
	inputs = Inputs.new(chimes, actions, driver)
	# the map of inputs answers its own two commands from anywhere
	for action: StringName in Inputs.COMMANDS:
		commands.register(Chimes.GLOBAL, action, inputs)
	# the game's bus answers a player's volume and muting from anywhere
	sound_bus = SoundBus.new(chimes)
	for action: StringName in SoundBus.COMMANDS:
		commands.register(Chimes.GLOBAL, action, sound_bus)
	# the sounds after the notifications, whose arriving rings the look's sound
	sounds = Sounds.new(chimes, driver, prompts, canvas, sound_bus)
	ui.inputs = inputs
	# the look put on dressed for the language on, now there is one: its font for that language's script
	Look.dress(canvas.theme, Language.written_in())
	# the language answers its own change from anywhere
	commands.register(Chimes.GLOBAL, Language.CHANGES_LANGUAGE, ui.language)
	# the clock answers reduced motion from anywhere, so a settings row turns it
	commands.register(Chimes.GLOBAL, Motion.REDUCES, ui.motion)
	var rate := DisplayServer.screen_get_refresh_rate()
	# the frame measured against the display's own rate, or sixty where it does not say - headless, and some virtual displays
	budget = FrameBudget.new(chimes, 1000.0 / (rate if rate > 0.0 else FRAME_RATE), FRAME_SHARE, FRAME_RUN)
	jobs = Jobs.new(chimes, budget, JOBS_AT_ONCE, JOBS_WAITING, false)
	# every piece beside the app, Back before the shortcuts, so a place's own press on the cancel key is heard first (go_back.gd)
	for node: Node in [driver, commands, prompts, inputs, notifications, sound_bus, sounds, budget, jobs, TypedOn.new(self, driver), GoBack.new(self, driver, commands), FirstLit.new(self, driver), Shortcuts.new(inputs, driver, commands)]:
		ui.also(node)
	asked.wired(self)
	ui.start(asked.describe(), asked.broken, builds_over_msec == 0.0)
	_joining = BuiltOverFrames.new(self, canvas, ui, builds_over_msec) if builds_over_msec > 0.0 else null
	# the walk begun once everything stands, where the application has one; it waits its own frames, so it is simply begun
	_probe = asked.probe() if OS.get_cmdline_user_args().has(PROBE_SWITCH) else null
	if _probe != null:
		_probe.run()


## A model of the application: put in the tree beside it, and told every
## action it answers (controller.gd) from anywhere. A model that answers for
## ONE PLACE is handed to that place instead - ui.screen(named, content,
## model) - and is told its actions there, so a region is never written here.
## The model comes back, for the application to hold. Something that is not
## a model - a far side the application stands in for, the developer's
## console - goes beside the app with ui.also instead.
func model(made: Controller) -> Controller:
	ui.also(made)
	commands.stand(Chimes.GLOBAL, made)
	return made


## Let go while the game goes on: taken down `budget_msec` of a frame at a time, then freed, where leaving the tree
## would free all of it in one frame (take_down.gd). Hide it and stop it first; it is not drawn while it goes.
func let_go(budget_msec: float = 8.0) -> void:
	finish_building(false)
	TakeDown.over_frames(self, canvas, jobs, chimes, budget_msec)


## Built over frames and not yet all joined: the rest joined and the app started now, or, not `wanted`, let go of.
func finish_building(wanted: bool = true) -> void:
	if _joining != null:
		_joining.all_now() if wanted else _joining.drop()
		_joining = null


## The pieces so far, for whoever stands in for this node to hold: nothing, when nobody does.
func wired(_app: Node) -> void:
	pass


## The look on the canvas: the floor's neutral one unless the application says.
func look() -> Theme:
	return Themes.new(Themes.NEUTRAL)


## The prompts' sources: none unless the application says.
func sources() -> Array[StringName]:
	return []


## The register's actions and their words: none unless the application says.
func declare(_actions: Actions) -> void:
	pass


## The app's description, its models made on the way, and its pop-ups
## described where they are used.
func describe() -> Desc:
	return ui.app(&"app", [])


## The walk that stands in for a reader, made once the interface stands and
## begun where --probe was asked for: none unless the application says.
func probe() -> RefCounted:
	return null


## Told each app whose tree is broken, and its faults: what the game shows in its places (none, unless the game says).
static var when_broken: Callable = func(_app: Control, _faults: Array) -> void: pass
## The tree broken, each fault said already: the app stands empty but for when_broken's. An app never quits the game.
func broken(faults: Array) -> void:
	when_broken.call(self, faults)
