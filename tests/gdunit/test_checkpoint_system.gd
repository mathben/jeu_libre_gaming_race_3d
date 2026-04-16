extends GdUnitTestSuite

var _system: CheckpointSystem

func before_test() -> void:
	_system = CheckpointSystem.new()
	_system.total_checkpoints = 4
	add_child(_system)

func after_test() -> void:
	_system.queue_free()

func test_initial_state() -> void:
	assert_int(_system.current_lap).is_equal(0)
	assert_int(_system.next_checkpoint_index).is_equal(0)
	assert_float(_system.best_lap_time).is_equal(-1.0)

func test_checkpoint_hit_increments_index() -> void:
	_system.on_checkpoint_entered(0)
	assert_int(_system.next_checkpoint_index).is_equal(1)

func test_wrong_checkpoint_ignored() -> void:
	_system.on_checkpoint_entered(2)
	assert_int(_system.next_checkpoint_index).is_equal(0)

func test_full_lap_increments_lap_counter() -> void:
	_system.on_checkpoint_entered(0)
	_system.on_checkpoint_entered(1)
	_system.on_checkpoint_entered(2)
	_system.on_checkpoint_entered(3) # finish line = checkpoint 0 next lap
	assert_int(_system.current_lap).is_equal(1)
	assert_int(_system.next_checkpoint_index).is_equal(0)

func test_lap_time_recorded() -> void:
	_system.race_start()
	_system.on_checkpoint_entered(0)
	_system.on_checkpoint_entered(1)
	_system.on_checkpoint_entered(2)
	# Simulate time passing
	_system._elapsed_time = 65.432
	_system.on_checkpoint_entered(3)
	assert_float(_system.last_lap_time).is_greater(0.0)
