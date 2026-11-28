%% Generador de códigos GPS polares interpolados para nss muestras/chip

function cint = genera_codigos_GPS(nss)

% Inicialización de los registros de desplazamiento
reg1=ones(1,10);
reg2=ones(1,10);

Ncod=37;
LenCod=1023;
codigo=zeros(Ncod,LenCod);
fase=[2  6 ; 3  7 ; 4 8 ; 5  9 ; ...
      1  9 ; 2 10 ; 1 8 ; 2  9 ; ...
      3 10 ; 2  3 ; 3 4 ; 5  6 ; ...
      6  7 ; 7  8 ; 8 9 ; 9 10 ; ...
      1  4 ; 2  5 ; 3 6 ; 4  7 ; ...
      5  8 ; 6  9 ; 1 3 ; 4  6 ; ...
      5  7 ; 6  8 ; 7 9 ; 8 10 ; ...
      1  6 ; 2  7 ; 3 8 ; 4  9 ; ...
      5 10 ; 4 10 ; 1 7 ; 2  8 ; ...
      4 10];
Nfases=size(fase,1);

% Bucle de generación
for n=1:LenCod
    G1=reg1(10);
    for nsat=1:Nfases
        G2i=mod(sum(reg2(fase(nsat,:))),2);
        Gout=mod(G1+G2i,2);
        codigo(nsat,n)=Gout;
    end
    G1b=mod(sum(reg1([3,10])),2);
    G2b=mod(sum(reg2([2,3,6,8,9,10])),2);
    reg1=[G1b reg1(1:9)];
    reg2=[G2b reg2(1:9)];
end

% Interpolación para nss muestras por chip
cint=zeros(Ncod,LenCod*nss);
for k=1:Ncod
    for kk=1:nss
        cint(k,(kk-1)+[1:nss:nss*LenCod])=2*codigo(k,:)-1;
    end
end

% Grabación de los códigos
if(0)
    save GPS_gold.mat cint
end

% Prueba de correlación
if(0)
    c1=cint(7,:);
    c2=cint(3,:);
    xc1=xcorr(c1,c1);
    xc2=xcorr(c2,c2);
    xc12=xcorr(c1,c2);
    subplot(3,1,1);plot(xc1); axis([-Inf Inf -100*nss 1100*nss]);
    subplot(3,1,2);plot(xc2); axis([-Inf Inf -100*nss 1100*nss]);
    subplot(3,1,3);plot(xc12); axis([-Inf Inf -100*nss 100*nss]);
    fprintf('C1=%.0f C2=%.0f C12=%.0f\n',max(abs(xc1)),max(abs(xc2)),max(abs(xc12)));
end
end
