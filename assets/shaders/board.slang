// SPDX-FileCopyrightText : © 2026 Galvanized Logic Inc.
// SPDX-License-Identifier: MIT

// original game board background shader based on some basic
// glsl concepts from https://www.shadertoy.com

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

struct ModelUniforms
{
	float4x4 model;
	float4	 color;
	float4	 f4;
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

	// standard shadertoy variables expected by main
	float iTime;	  // in seconds
	float2 iResolution; // screen resolution in pixels

	// constants for the end game tada effect.
	const float bright = 0.001; // ring brightness.
	const float radius = 0.068; // size of the tada rings.

	iResolution = float2(mu.f4.xy);
	iTime = mu.f4.z;
	float2 fragCoord = i.position.xy;
	float2 uv = fragCoord/iResolution.xy;
	float seed = mu.f4.w;

	// primary input game color
	float4 c1 = mu.color;

	// create a randomized swirly pattern based on supplied seed and color.
	// The loop iterations makes it swirly.
	float seedX = seed*9.0; // larger can slightly smooth the effect.
	float scale = 0.0037;	// smaller zooms in on repeating pattern.
	float2 p = fragCoord * scale;
	for (int cnt=1; cnt<11; cnt++) {
		p.x += 0.37/float(cnt)* sin(float(cnt)*3.1*p.y+seedX) + seedX;
		p.y += 0.37/float(cnt)* cos(float(cnt)*3.1*p.x+seedX) + seedX;
	}

	// skew the swirl towards the given color and lighten it up a bit.
	float squash = 0.33;			 // scale down sin/cos range from -1:1.
	float lighten = 0.7 + seed*0.25; // lighten up the colors.
	float r=cos(sin(p.x) - sin(p.y)+seedX*2.0)*squash+lighten;
	float g=sin(cos(p.x) + cos(p.y)-seedX*2.0)*squash+lighten;
	float b=(sin(cos(p.x) * cos(p.y)+seedX*2.0) - cos(sin(p.x) * sin(p.y) + seedX*2.0))*squash+lighten;
	float4 swirl = float4(r, g, b, c1.w);

	// darken the outer edges by mixing a darker color
	// with a radial gradient.
	float4 dark = float4(c1.xyz*0.15, c1.w);
	float2 center = float2(0.5);
	float d = distance(uv, center);
	float4 fcolor = lerp(swirl, dark, sin(d*2.4));

	// add the end game tada effect when alpa is less than 1.0.
	// These are a group of rings that move according to an axis based on game seed.
	if (c1.w < 0.999) {
		float rings = 78.0; // higher for more rings.

		// convert seed from a 0:1 range into a 2D axis
		float2 axis = float2(160.0*seed, 160.0*seed+(seed*seed));

		// create the moving rings by combining cos/sin as a float2.
		// This is a unit circle when x==y and a complex closed curve when x!=y.
		// See: Lissajous curve on wikipedia.
		float ring = -0.3;
		float2 centr = 1.6 * (fragCoord.xy * 2.0 - iResolution) / min(iResolution.x, iResolution.y);
		centr.y -= 0.28; // lower to fit the empty space in a winning board.
		for (float cnt = 0.0; cnt < rings; cnt++) {
			float si = sin(iTime + cnt * 0.5 * axis.x);
			float co = cos(iTime + cnt * 0.5 * axis.y);
			ring += bright / abs(length(centr + float2(si, co)) - radius);
		}
		float4 tada = float4(float3(fcolor.xyz) * ring, 1.0);

		// combine with the normal background.
		fcolor = lerp(tada, fcolor, c1.w);
	}
	return fcolor;
}
