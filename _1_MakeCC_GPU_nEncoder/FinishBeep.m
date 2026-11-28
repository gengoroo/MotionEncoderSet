% ドレミファソラシド
fs = 44100;
dur = 0.25;
freq = [262 294 330 349 392 440 494 523];

y = [];
for f = freq
    t = 0:1/fs:dur;
    y = [y 0.5*sin(2*pi*f*t)];
end

sound(y, fs);