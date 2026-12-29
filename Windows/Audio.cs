using NAudio.CoreAudioApi;
using NAudio.Wave;
using NAudio.Wave.SampleProviders;

namespace PetMouse;

// PCM and envelope from Voices.wave. VolumeSampleProvider changes this
// stream only, never the device or the user's mixer volume.
sealed class Audio : IDisposable
{
    WaveOutEvent? player;
    RawSourceWaveStream? source;
    VolumeSampleProvider? stream;
    double last = -1, nextRead, nextDevice;
    MMDevice? device;
    MMDeviceEnumerator? devices;
    float? previous;
    public float? Change(double now)
    {
        if (now < nextRead) return null;
        nextRead = now + .05;
        try
        {
            if (now >= nextDevice)
            {
                nextDevice = now + 1.5;
                devices ??= new();
                var output = devices.GetDefaultAudioEndpoint(DataFlow.Render, Role.Multimedia);
                if (device == null || device.ID != output.ID) { device?.Dispose(); device = output; previous = null; }
                else output.Dispose();
            }
            if (device == null) return null;
            var v = device.AudioEndpointVolume;
            var volume = v.Mute ? 0 : v.MasterVolumeLevelScalar;
            bool changed = previous.HasValue && Abs(previous.Value - volume) > .001;
            previous = volume;
            return changed ? volume : null;
        }
        catch (COMException) { device?.Dispose(); device = null; previous = null; return null; }
    }
    public void Call(Pet pet, double strength, double now)
    {
        if (strength <= 0) { Stop(); return; }
        if (now - last < .42 && stream != null) { stream.Volume = (float)strength; return; }
        Stop();
        try
        {
            source = new RawSourceWaveStream(new MemoryStream(Wave(pet)), new WaveFormat(22050, 16, 1));
            stream = new VolumeSampleProvider(source.ToSampleProvider()) { Volume = (float)strength };
            player = new WaveOutEvent { DesiredLatency = 60, NumberOfBuffers = 3 };
            player.Init(stream.ToWaveProvider16());
            player.Play(); last = now;
        }
        catch (Exception ex) when (ex is NAudio.MmException or InvalidOperationException or COMException) { Stop(); }
    }
    public void Stop()
    {
        player?.Dispose(); player = null; stream = null; source?.Dispose(); source = null; last = -1;
    }
    public void Dispose() { Stop(); device?.Dispose(); devices?.Dispose(); }
    static byte[] Wave(Pet p)
    {
        const int rate = 22050, count = rate * 2 / 5;
        var data = new byte[count * 2]; double phase = 0;
        bool yip = p.family == Family.dogs || p == Pet.fox;
        double pitch = p switch { Pet.fox => 380, Pet.shiba => 345, Pet.redPanda => 1150, Pet.hamster => 1300, Pet.bunny => 1220, _ => 360 };
        for (int i = 0; i < count; i++)
        {
            // MeowCursor's yip and squeak pitch contours, as in Audio.swift.
            if (p.meow)
            {
                double time = (double)i / rate, duration = yip ? .15 : .12;
                if (time >= duration) break;
                double peak = yip ? .045 : .05, rise = yip ? 1.48 : 1.38, end = yip ? .65 : .95;
                double ratio = time < peak ? .85 * Pow(rise / .85, time / peak) : rise * Pow(end / rise, (time - peak) / (duration - peak - .01));
                phase += 2 * PI * pitch * ratio / rate;
                double gain = time < .015 ? time / .015 : Exp(-7 * (time - .015) / (duration - .015));
                double tone = yip ? Sin(phase) - .48 * Sin(2 * phase) + .24 * Sin(3 * phase) : Sin(phase) * .72;
                short call = (short)(13000 * gain * tone);
                data[i * 2] = (byte)call; data[i * 2 + 1] = (byte)(call >> 8);
                continue;
            }
            double u = (double)i / count;
            double f = p.family switch
            {
                Family.cats => 445 + 255 * Sin(4.4 * u) + 12 * Sin(36 * u),
                Family.dogs => 290 + 115 * Sin(11 * u) + 24 * Sin(64 * u),
                Family.wild => 245 + 170 * Sin(4.1 * u) + 10 * Sin(60 * u),
                Family.farm => 365 + 55 * Sin(4 * u) + 28 * Sin(32 * u),
                _ => 520 + 108 * Sin(17 * u)
            };
            phase += 2 * PI * f / rate;
            double envelope = Min(1, u * 24) * Min(1, (1 - u) * 5);
            double vibrato = p == Pet.sheep ? .76 + .22 * Sin(u * 32) : .9 + .08 * Sin(u * 90);
            double sample = Sin(phase) + .44 * Sin(phase * 2) + .23 * Sin(phase * 3) + .18 * Sin(phase * 5);
            short v = (short)(14000 * envelope * vibrato * sample);
            data[i * 2] = (byte)v; data[i * 2 + 1] = (byte)(v >> 8);
        }
        return data;
    }
}

#if !PETMOUSE_BRIDGE
class Volume
{
    public double Level = .5, Demo = .5;
    public bool Desktop, Held;
    double start = -10, last = -10, until, restore = double.PositiveInfinity;
    public bool Visible(double now) => Held || now < until;
    public double Fade(double now) => Clamp(Min(now - start, Held ? 1 : until - now) / .16, 0, 1);
    public VolumeCall? Reaction(double now) => now - last < 1.1 ? new(now - start, 1.1 - now + last, Level) : null;
    public void Set(double now, double value, bool desktop = false, bool dragging = false)
    {
        if (Reaction(now) == null) start = now;
        last = now; until = now + 1.5; Level = Clamp(value, 0, 1); Desktop = desktop; Held = dragging; restore = double.PositiveInfinity;
    }
    public void Preview(double now) { Set(now, Demo + (Demo <= .8 ? .2 : -.2)); restore = now + .55; }
    public bool Tick(double now)
    {
        if (now < restore) return false;
        restore = double.PositiveInfinity; Level = Demo; until = now + 1.5; return true;
    }
    public void Release(double now) { if (Held) { Held = false; until = now + 1.5; } }
    public void Hide() { last = -10; until = 0; Held = false; restore = double.PositiveInfinity; }
}
#endif
