Texture2D terminalTexture : register(t0);
Texture2D chibiFrames : register(t1);
SamplerState terminalSampler : register(s0);

cbuffer PixelShaderSettings : register(b0)
{
    float Time;
    float Scale;
    float2 Resolution;
    float4 Background;
};

float4 main(float4 position : SV_POSITION, float2 uv : TEXCOORD) : SV_TARGET
{
    float4 terminalColor = terminalTexture.Sample(terminalSampler, uv);
    uint atlasWidth, atlasHeight;
    chibiFrames.GetDimensions(atlasWidth, atlasHeight);
    if (atlasWidth < 4 || atlasHeight == 0)
    {
        return terminalColor;
    }
    const float2 frameSize = float2(atlasWidth / 4, atlasHeight);
    const float spriteScale = atlasHeight == 24 ? max(1.0, floor(2.0 * Scale)) : 60.0 * Scale / atlasHeight;
    const float2 size = frameSize * spriteScale;
    const float margin = 6.0 * Scale;
    const float2 pixel = uv * Resolution;
    const float top = floor(Resolution.y - size.y - margin);

    // Stay in the profile's bottom padding so the shell text stays legible.
    [branch]
    if (top < 0.0 || pixel.y < top || pixel.y >= top + size.y ||
        Resolution.x < size.x + 2.0 * margin)
    {
        return terminalColor;
    }

    const float elapsed = fmod(Time, 24.0);
    const bool returning = elapsed >= 16.0;
    const bool walking = elapsed < 8.0 || returning;
    const float progress = returning ? (24.0 - elapsed) / 8.0 : saturate(elapsed / 8.0);
    const float left = floor(lerp(margin, Resolution.x - size.x - margin, progress));
    const float localX = pixel.x - left;
    if (localX < 0.0 || localX >= size.x)
    {
        return terminalColor;
    }

    int2 spritePixel = min(int2(floor(float2(localX, pixel.y - top) / spriteScale)), int2(frameSize) - 1);
    if (returning)
    {
        spritePixel.x = int(frameSize.x) - 1 - spritePixel.x;
    }
    int frame = walking ? int(fmod(floor(Time * 6.0), 2.0)) : (elapsed < 11.0 ? 2 : 3);
    spritePixel.x += frame * int(frameSize.x);
    float4 sprite = chibiFrames.Load(int3(spritePixel, 0));
    return sprite.a > 0.5 ? float4(sprite.rgb, 1.0) : terminalColor;
}
