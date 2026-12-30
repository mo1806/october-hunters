shader_type spatial;
// Black window film: from outside nothing of the cabin shows; from inside, and over the lamps, it is ordinary glass.
render_mode blend_mix, cull_disabled, depth_draw_always, specular_schlick_ggx;
#define FILM
#include "car_pane.gdshaderinc"
