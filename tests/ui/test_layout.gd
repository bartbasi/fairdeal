# Fair Deal Solitaire. Copyright 2026 Play, Inc.
# Free software under the GNU GPL v3 with additional terms: see LICENSE and NOTICE.
extends "res://tests/base_test.gd"
## Layout: portrait or landscape from the window size alone (ARCH 8.2), and the safe area.


func test_the_layout_table_of_arch_8_2() -> void:
	assert_false(Layout.is_landscape(Vector2(904, 2316)), "Fold5 cover")
	assert_false(Layout.is_landscape(Vector2(1080, 2400)), "20:9 phone")
	assert_false(Layout.is_landscape(Vector2(1080, 1920)), "16:9 phone")
	assert_false(Layout.is_landscape(Vector2(1600, 2560)), "16:10 tablet upright")
	assert_true(Layout.is_landscape(Vector2(1536, 2048)), "4:3 tablet upright")
	assert_true(Layout.is_landscape(Vector2(1812, 2176)), "Fold5 inner")
	assert_true(Layout.is_landscape(Vector2(2176, 1812)), "Fold5 inner turned")


func test_the_fold5_viewports() -> void:
	assert_false(Layout.is_landscape(Vector2(1080, 2767)), "cover, 1080 x 2767 lpx")
	assert_true(Layout.is_landscape(Vector2(1998, 2400)), "inner, 1998 x 2400 lpx")


func test_the_boundary_is_height_below_one_and_a_half_widths() -> void:
	assert_false(Layout.is_landscape(Vector2(1000, 1500)), "exactly 1.5 is portrait")
	assert_false(Layout.is_landscape(Vector2(1000, 1500.5)))
	assert_true(Layout.is_landscape(Vector2(1000, 1499.5)))
	assert_true(Layout.is_landscape(Vector2(1000, 1000)), "square")
	assert_true(Layout.is_landscape(Vector2(2000, 1000)), "wider than tall")


func test_a_window_with_no_size_is_portrait() -> void:
	assert_false(Layout.is_landscape(Vector2.ZERO))
	assert_false(Layout.is_landscape(Vector2(0, 100)))
	assert_false(Layout.is_landscape(Vector2(100, 0)))


func test_the_layout_never_depends_on_anything_but_the_size() -> void:
	# The same shape at two scales gives the same answer.
	assert_eq(Layout.is_landscape(Vector2(540, 1200)), Layout.is_landscape(Vector2(1080, 2400)))
	assert_eq(Layout.is_landscape(Vector2(1000, 1499)), Layout.is_landscape(Vector2(2000, 2998)))


func test_the_cover_safe_area_maps_into_the_viewport() -> void:
	# 904 x 2316 px shown as 1080 x 2767 lpx, with the 85 px camera cutout on top.
	var safe: Rect2 = Layout.safe_in_viewport(Vector2(1080, 2767), Vector2(904, 2316), Vector2.ZERO, Rect2(0, 85, 904, 2231), 64.0)
	assert_near(safe.position.y, 85.0 * 1080.0 / 904.0, 0.01)
	assert_near(safe.size.x, 1080.0, 0.01)
	assert_near(safe.end.y, 2767.0 - 64.0, 0.01, "the gesture margin stays clear")


func test_the_safe_area_follows_the_window_position() -> void:
	var safe: Rect2 = Layout.safe_in_viewport(Vector2(1000, 1000), Vector2(500, 500), Vector2(100, 100), Rect2(150, 100, 300, 500))
	assert_near(safe.position.x, 100.0, 0.01)
	assert_near(safe.size.x, 600.0, 0.01)


func test_a_useless_safe_area_gives_the_whole_viewport() -> void:
	var whole: Rect2 = Rect2(0, 0, 1080, 2400)
	assert_eq(Layout.safe_in_viewport(Vector2(1080, 2400), Vector2(432, 960), Vector2.ZERO, Rect2()), whole)
	assert_eq(Layout.safe_in_viewport(Vector2(1080, 2400), Vector2.ZERO, Vector2.ZERO, Rect2(0, 0, 10, 10)), whole)
	assert_eq(Layout.safe_in_viewport(Vector2(1080, 2400), Vector2(432, 960), Vector2.ZERO, Rect2(5000, 5000, 10, 10)), whole)


func test_the_gesture_margin_only_shortens() -> void:
	var full: Vector2 = Vector2(1080, 2767)
	var whole: Rect2 = Rect2(Vector2.ZERO, full)
	assert_eq(Layout.keep_bottom_clear(whole, full, 64.0), Rect2(0, 0, 1080, 2703))
	var already: Rect2 = Rect2(0, 0, 1080, 2600)
	assert_eq(Layout.keep_bottom_clear(already, full, 64.0), already, "a larger inset stays")
	assert_eq(Layout.keep_bottom_clear(whole, full, 0.0), whole)
	var tiny: Rect2 = Rect2(0, 2700, 1080, 67)
	assert_eq(Layout.keep_bottom_clear(tiny, full, 64.0), tiny, "never shorter than one touch target")


func test_a_sub_viewport_has_no_cutouts() -> void:
	var vp: SubViewport = SubViewport.new()
	vp.size = Vector2i(1080, 2767)
	assert_eq(Layout.safe_rect(vp), Rect2(0, 0, 1080, 2767))
	vp.free()


func test_the_touch_target_is_160_lpx() -> void:
	assert_eq(Layout.MIN_TOUCH, 160.0)
	assert_true(Layout.MIN_TOUCH / 3.14 >= 48.0, "at least 48 dp on the cover")
