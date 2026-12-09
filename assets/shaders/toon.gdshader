shader_type spatial;
// 기본 빛(부드러운 음영). 빛 3단계는 0.2.42에서 뺐다 (기획서 7.2)
render_mode specular_disabled;

uniform vec4 albedo : source_color = vec4(1.0); // 단색, 모델이면 텍스처에 곱한다(피해 표시)
uniform sampler2D albedo_tex : source_color, filter_nearest, repeat_disable; // 모델의 팔레트 텍스처 (없으면 흰색)

void fragment() {
	ALBEDO = albedo.rgb * texture(albedo_tex, UV).rgb;
	ROUGHNESS = 1.0;
	METALLIC = 0.0;
}
