% Análisis de un fichero WAV estereo
%
%[x,Fs]=audioread('rec1_44100_7500_Nss18.wav');
[x,Fs]=audioread('rec1_44100_6000_Nss11.wav');
%
x=x(2*Fs:end,:);
N=min(2*Fs,length(x));
figure(1)
subplot(2,1,1);plot(x(1:N,1));title('Left');
subplot(2,1,2);plot(x(1:N,2));title('Right');
figure(2)
subplot(2,1,1);pwelch(x(:,1),hamming(1024),0.5,1024,Fs,'db');title('PSD left');
subplot(2,1,2);pwelch(x(:,2),hamming(1024),0.5,1024,Fs,'db');title('PSD left');
