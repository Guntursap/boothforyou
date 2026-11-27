#include <flutter/runtime_effect.glsl>

uniform  sampler2D uLut;
uniform  vec2 uSize;
uniform  float uFlipY;
uniform  sampler2D uImage;
uniform  float uHasLut;
uniform  float uIntensity;
uniform  float uBrightness;
uniform  float uContrast;
uniform  float uSaturation;
uniform  float uWarmth;
uniform  float uVignette;
uniform  float uGrain;
uniform  float uSeed;

out vec4 fragColor;

void main()
{
  vec2 _fragCoord = FlutterFragCoord().xy;
     vec2 _137 = _fragCoord / uSize;
     vec2 _431 = vec2(0.0);
    if (uFlipY > 0.5)
    {
        _431 = vec2(_137.x, 1.0 - _137.y);
    }
    else
    {
        _431 = _137;
    }
     vec4 _163 = texture(uImage, _431);
     float _167 = _163.w;
     vec3 _432 = vec3(0.0);
    if (_167 > 0.001000000047497451305389404296875)
    {
        _432 = _163.xyz / vec3(_167);
    }
    else
    {
        _432 = _163.xyz;
    }
     vec3 _433 = vec3(0.0);
    if (uHasLut > 0.5)
    {
         vec3 _353 = clamp(_432, vec3(0.0), vec3(1.0));
         float _356 = _353.z * 63.0;
         float _358 = floor(_356);
         float _361 = min(_358 + 1.0, 63.0);
         vec2 _371 = ((_353.xy * 63.0) + vec2(0.5)) * vec2(0.001953125);
        _433 = mix(_432, mix(texture(uLut, (vec2(mod(_358, 8.0), floor(_358 * 0.125)) * 0.125) + _371).xyz, texture(uLut, (vec2(mod(_361, 8.0), floor(_361 * 0.125)) * 0.125) + _371).xyz, vec3(_356 - _358)), vec3(clamp(uIntensity, 0.0, 1.0)));
    }
    else
    {
        _433 = _432;
    }
     vec3 _217 = (((_433 * (1.0 + (uBrightness * 0.60000002384185791015625))) - vec3(0.5)) * (1.0 + (uContrast * 0.699999988079071044921875))) + vec3(0.5);
     vec3 _231 = mix(vec3(dot(_217, vec3(0.2125999927520751953125, 0.715200006961822509765625, 0.072200000286102294921875))), _217, vec3(clamp(1.0 + uSaturation, 0.0, 2.0)));
     float _235 = uWarmth * 0.100000001490116119384765625;
     vec3 _427 = _231;
    _427.x = _231.x + _235;
    _427.z = _231.z - _235;
     vec3 _434 = vec3(0.0);
    if (uVignette > 0.001000000047497451305389404296875)
    {
        _434 = _427 * (1.0 - ((smoothstep(0.3499999940395355224609375, 0.949999988079071044921875, length((_137 - vec2(0.5)) * vec2(max(uSize.x / uSize.y, 1.0), max(uSize.y / uSize.x, 1.0)))) * uVignette) * 0.85000002384185791015625));
    }
    else
    {
        _434 = _427;
    }
     vec3 _435 = vec3(0.0);
    if (uGrain > 0.001000000047497451305389404296875)
    {
        _435 = _434 + vec3((((fract(sin(dot(_fragCoord + vec2(uSeed), vec2(12.98980045318603515625, 78.233001708984375))) * 43758.546875) - 0.5) * uGrain) * 0.1599999964237213134765625) * max(1.0 - (abs(dot(_434, vec3(0.2125999927520751953125, 0.715200006961822509765625, 0.072200000286102294921875)) - 0.5) * 1.39999997615814208984375), 0.1500000059604644775390625));
    }
    else
    {
        _435 = _434;
    }
    fragColor = vec4(clamp(_435, vec3(0.0), vec3(1.0)) * _167, _167);
}
