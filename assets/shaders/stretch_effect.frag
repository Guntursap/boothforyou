#include <flutter/runtime_effect.glsl>

uniform  vec2 u_size;
uniform  float u_overscroll_y;
uniform  float u_overscroll_x;
uniform  float u_interpolation_strength;
uniform  sampler2D u_texture;
uniform  float u_max_stretch_intensity;

out vec4 frag_color;

void main()
{
  vec2 _fragCoord = FlutterFragCoord().xy;
     vec2 _189 = _fragCoord / u_size;
     float _194 = _189.x;
     float _198 = _189.y;
    bool _204 = u_overscroll_y != 0.0;
     float _210 = _204 ? u_overscroll_y : u_overscroll_x;
     float _215 = 1.0 / (1.0 + abs(_210));
     float _218 = _215 - 1.0;
     float _561 = 0.0;
    if (_204)
    {
        _561 = _194;
    }
    else
    {
         float _560 = 0.0;
        do
        {
            if (_210 > 0.0)
            {
                if (_194 <= 1.0)
                {
                     float _370 = 1.0 - _194;
                    _560 = _215 - (_370 / (1.0 + (_210 * mix(1.0, _370, u_interpolation_strength))));
                    break;
                }
                else
                {
                    _560 = _218 + _194;
                    break;
                }
                break; // unreachable workaround
            }
            else
            {
                if (_210 < 0.0)
                {
                    if (_194 >= 0.0)
                    {
                        _560 = 1.0 - (_215 - (_194 / (1.0 + ((-_210) * mix(1.0, _194, u_interpolation_strength)))));
                        break;
                    }
                    else
                    {
                        _560 = (1.0 - _215) + _194;
                        break;
                    }
                    break; // unreachable workaround
                }
                else
                {
                    _560 = _194;
                    break;
                }
                break; // unreachable workaround
            }
            break; // unreachable workaround
        } while(false);
        _561 = _560;
    }
     float _563 = 0.0;
    if (_204)
    {
         float _562 = 0.0;
        do
        {
            if (_210 > 0.0)
            {
                if (_198 <= 1.0)
                {
                     float _502 = 1.0 - _198;
                    _562 = _215 - (_502 / (1.0 + (_210 * mix(1.0, _502, u_interpolation_strength))));
                    break;
                }
                else
                {
                    _562 = _218 + _198;
                    break;
                }
                break; // unreachable workaround
            }
            else
            {
                if (_210 < 0.0)
                {
                    if (_198 >= 0.0)
                    {
                        _562 = 1.0 - (_215 - (_198 / (1.0 + ((-_210) * mix(1.0, _198, u_interpolation_strength)))));
                        break;
                    }
                    else
                    {
                        _562 = (1.0 - _215) + _198;
                        break;
                    }
                    break; // unreachable workaround
                }
                else
                {
                    _562 = _198;
                    break;
                }
                break; // unreachable workaround
            }
            break; // unreachable workaround
        } while(false);
        _563 = _562;
    }
    else
    {
        _563 = _198;
    }
    frag_color = texture(u_texture, vec2(_561, 1.0 - _563));
}
