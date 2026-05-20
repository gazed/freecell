// SPDX-FileCopyrightText : © 2026 Galvanized Logic Inc.
// SPDX-License-Identifier: MIT

// card is the playing card shader.

struct VIn {
	float3 position : POSITION0;
	float2 texcoord;
};

struct SceneUniforms
{
	float4x4 proj;
	float4x4 view;
};
layout(set=0, binding=0) ConstantBuffer<SceneUniforms> su;

static const int COLOR = 0;
layout(set = 1, binding = 0) public uniform Sampler2D samplers[1];

struct ModelUniforms
{
	float4x4 model;
	float4	 color;
}
layout(push_constant) ModelUniforms mu;

struct VOut
{
	float4 position : SV_POSITION;
	float2 texcoord;
};

[shader("vertex")]
VOut vertMain(VIn i) {
	VOut o;
	o.texcoord = i.texcoord;
	o.position = mul(su.proj, mul(su.view, mul(mu.model, float4(i.position.xy, 0.0, 1.0))));
	return o;
}

[shader("fragment")]
float4 fragMain(VOut i) {
	float2 uv = i.texcoord;
	float4 fcolor = samplers[COLOR].Sample(i.texcoord);

	// create a gradient for the foreground color
	float dist = distance(uv, float2(0.25, 0.5)) * 2.0;
	float4 grad = lerp(float4(1.0,1.0,1.0,1.0), mu.color, dist);
	return fcolor * grad;
}
