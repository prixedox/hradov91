extends GutTest

const DT := 1.0 / 60.0


func _body(seed := 0) -> BodyMesh:
	var body := BodyMesh.build(seed)
	add_child_autofree(body)
	return body


func _bone_at(body: BodyMesh, bone: int) -> Vector3:
	return body.skeleton.get_bone_global_pose(bone).origin


## Height of the lower of the two soles, in the body's own space.
func _lowest_sole(body: BodyMesh) -> float:
	var lowest := INF
	for foot: int in [BodyParts.Bone.L_FOOT, BodyParts.Bone.R_FOOT]:
		var pose := body.skeleton.get_bone_global_pose(foot)
		for p: Vector3 in [Vector3(0, -BodyParts.ANKLE_HEIGHT, 0.06), Vector3(0, -BodyParts.ANKLE_HEIGHT, -0.2)]:
			lowest = minf(lowest, (pose * p).y)
	return lowest


func _knee_bend(body: BodyMesh) -> float:
	return absf(body.skeleton.get_bone_pose_rotation(BodyParts.Bone.L_SHIN).get_euler().x)


func test_every_outfit_and_hair_builds() -> void:
	var outfits := {}
	var hairs := {}
	for seed in 41:
		var body := BodyMesh.build(seed)
		outfits[body.get_meta("outfit")] = true
		hairs[body.get_meta("hair")] = true
		assert_not_null(body.find_child("Body", true, false), "seed %d has a body mesh" % seed)
		assert_eq(body.skeleton.find_bone("Head"), BodyParts.Bone.HEAD, "seed %d has a head bone" % seed)
		body.free()
	for o: StringName in BodyMesh.OUTFITS:
		assert_true(outfits.has(o), "outfit %s appears" % o)
	for h: StringName in BodyMesh.HAIRS:
		assert_true(hairs.has(h), "hair %s appears" % h)


func test_same_seed_same_look() -> void:
	for seed in 10:
		assert_eq(BodyMesh.outfit_for(seed), BodyMesh.outfit_for(seed))
		assert_eq(BodyMesh.hair_for(seed), BodyMesh.hair_for(seed))


func test_coat_has_skirt() -> void:
	var seed := 0
	while BodyMesh.outfit_for(seed) != &"coat":
		seed += 1
	var body := BodyMesh.build(seed)
	assert_not_null(body.find_child("CoatSkirt", true, false))
	body.free()


func test_bald_has_no_hair() -> void:
	var seed := 0
	while BodyMesh.hair_for(seed) != &"bald":
		seed += 1
	var body := BodyMesh.build(seed)
	assert_null(body.find_child("Hair", true, false))
	body.free()


func test_body_mesh_is_skinned_to_the_skeleton() -> void:
	var body := _body()
	var mesh: MeshInstance3D = body.find_child("Body", true, false)
	assert_eq(mesh.get_node(mesh.skeleton), body.skeleton)
	assert_eq(mesh.skin.get_bind_count(), BodyParts.BONE_NAMES.size())


func test_a_sole_stays_on_the_ground_walking_and_running() -> void:
	for speed: float in [0.0, FootMotor.WALK_SPEED, FootMotor.RUN_SPEED]:
		var body := _body()
		body.set_speed(speed)
		for i in 120:
			body._process(DT)
			assert_almost_eq(_lowest_sole(body), 0.0, 0.01, "speed %.1f frame %d" % [speed, i])


func test_knees_bend_in_the_swing_and_more_when_running() -> void:
	var peaks := []
	for speed: float in [FootMotor.WALK_SPEED, FootMotor.RUN_SPEED]:
		var body := _body()
		body.set_speed(speed)
		var peak := 0.0
		for i in 120:
			body._process(DT)
			peak = maxf(peak, _knee_bend(body))
		peaks.append(peak)
	assert_gt(peaks[0], 0.8, "walking knee bends past 45 degrees")
	assert_gt(peaks[1], peaks[0] + 0.4, "running bends the knee further")


func test_feet_take_turns() -> void:
	var body := _body()
	body.set_speed(FootMotor.WALK_SPEED)
	var left_ahead := false
	var right_ahead := false
	for i in 90:
		body._process(DT)
		var dz := _bone_at(body, BodyParts.Bone.L_FOOT).z - _bone_at(body, BodyParts.Bone.R_FOOT).z
		left_ahead = left_ahead or dz < -0.3
		right_ahead = right_ahead or dz > 0.3
	assert_true(left_ahead and right_ahead, "each foot steps out in front, more than 30 cm")


func test_standing_still_still_breathes() -> void:
	var body := _body()
	body.set_speed(0.0)
	body._process(DT)
	var first := body.skeleton.get_bone_pose_rotation(BodyParts.Bone.CHEST)
	var moved := false
	for i in 120:
		body._process(DT)
		moved = moved or not body.skeleton.get_bone_pose_rotation(BodyParts.Bone.CHEST).is_equal_approx(first)
	assert_true(moved)


func test_aiming_holds_the_right_hand_out_in_front() -> void:
	var body := _body()
	body.aim_pose = true
	body._process(DT)
	var shoulder := _bone_at(body, BodyParts.Bone.R_UPPER_ARM)
	var hand := _bone_at(body, BodyParts.Bone.R_HAND)
	assert_lt(hand.z, shoulder.z - 0.45, "hand reaches forward")
	assert_almost_eq(hand.y, shoulder.y, 0.1, "at shoulder height")


func test_right_hand_follows_the_hand_bone() -> void:
	var body := _body()
	body.aim_pose = true
	body._process(DT)
	await wait_process_frames(1)
	var bone := body.skeleton.global_transform * body.skeleton.get_bone_global_pose(BodyParts.Bone.R_HAND)
	assert_almost_eq(body.right_hand().global_position, bone.origin, Vector3.ONE * 0.01)


func test_fallen_body_lies_flat_and_stops_moving() -> void:
	var body := _body()
	body.fall()
	body._process(DT)
	var pose := body.skeleton.get_bone_pose_rotation(BodyParts.Bone.CHEST)
	for i in 30:
		body._process(DT)
	assert_true(body.skeleton.get_bone_pose_rotation(BodyParts.Bone.CHEST).is_equal_approx(pose), "no breathing on the ground")
	assert_lt(body.to_global(Vector3.UP).y - body.global_position.y, 0.5, "lying down")
	body.rise()
	assert_almost_eq(body.rotation.x, 0.0, 0.001)
