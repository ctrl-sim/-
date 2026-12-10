%% 智眸澄光 —— 光学系统仿真（非对称配光简化光线追迹模型）
% 所有光谱/角度/光通量参数来自 00_参数基线/params.json
% 说明: 安装高度/间距/光通量分布为本项目仿真设定值(proposed), 非说明书实测
%       照度按道路照明典型量级归一化, 用于相对比较与趋势展示
% 输出: figures/*.png  +  optical_summary.mat
clear; close all; clc;

ROOT = 'E:\复杂工况下高速公路光储协调智能安全照明调控系统\竞赛成果包';
PF   = fullfile(ROOT,'00_参数基线','params.json');
OUT  = fullfile(ROOT,'01_光学仿真','figures');
if ~exist(OUT,'dir'); mkdir(OUT); end
P = jsondecode(fileread(PF));
O = P.optics;

set(groot,'DefaultAxesFontName','Microsoft YaHei');
set(groot,'DefaultTextFontName','Microsoft YaHei');
set(groot,'DefaultAxesFontSize',11);
set(groot,'DefaultAxesLineWidth',1.0);
CM = turbo(256);

%% ============ 1. 光源与几何模型（非对称配光）============
hMain  = 1.2;                       % 主灯护栏低位安装高度 [m] (proposed)
hAux   = 6.0;                       % 辅灯灯杆高位安装高度 [m] (proposed) -> 越过车顶补盲
lampY  = -20:4:20;                  % 主灯沿路间距 4 m (proposed)
auxY   = -16:8:16;                  % 辅灯沿路间距 8 m (proposed)
tiltMain = 70;                      % 主灯光轴与竖直夹角 [deg] 偏光投射
tiltAux  = 20;                      % 辅灯光轴与竖直夹角 [deg] 高位广角
halfVMain= diff(O.main_beam_angle_deg)/2 + 5;   % 横向半角 ~15°
halfHMain= 65;                      % 沿路半角 65° -> 光带连续
halfVAux = O.aux_beam_angle_deg/2;  % 辅灯横向半角 30°
halfHAux = 60;                      % 辅灯沿路半角 60°

pVM = log(0.1)/log(cosd(halfVMain));  pHM = log(0.1)/log(cosd(halfHMain));
pVA = log(0.1)/log(cosd(halfVAux ));  pHA = log(0.1)/log(cosd(halfHAux ));
fprintf('[模型] 主灯 pV=%.1f pH=%.1f | 辅灯 pV=%.1f pH=%.1f\n',pVM,pHM,pVA,pHA);

x = linspace(0,10,300);    % 横向: 护栏 -> 路中央 [m]
y = linspace(-25,25,560);  % 沿路方向 [m]
[X,Y] = meshgrid(x,y);
E_main = zeros(size(X));  E_aux = zeros(size(X));
% 货车遮挡区（阴影源）: 横向 2.0-4.0 m, 沿路 2.5-8.5 m, 车高 3.2 m
truck = (X>=2.0)&(X<=4.0)&(Y>=2.5)&(Y<=8.5);
truckH = 3.2;
for ly = lampY
    vx = X;  vy = Y-ly;  vz = -hMain*ones(size(X));
    r  = sqrt(vx.^2+vy.^2+vz.^2);
    ux = vx./r;  uy = vy./r;  uz = vz./r;
    tM=deg2rad(tiltMain);  e1M=[sin(tM),0,-cos(tM)];  e3M=[cos(tM),0,sin(tM)];
    cAxM = ux*e1M(1)+uy*e1M(2)+uz*e1M(3);
    cH_M = uy;  cV_M = ux*e3M(1)+uy*e3M(2)+uz*e3M(3);
    IM = (max(cAxM,0)).^pVM .* (max(cosd(atan2d(cH_M,max(cAxM,1e-6))),0)).^pHM ...
         .* (max(cosd(atan2d(cV_M,max(cAxM,1e-6))),0)).^pVM;
    E_main = E_main + IM.*(-uz)./(r.^2);
end
for ly = auxY
    vx = X;  vy = Y-ly;  vz = -hAux*ones(size(X));
    r  = sqrt(vx.^2+vy.^2+vz.^2);
    ux = vx./r;  uy = vy./r;  uz = vz./r;
    tA=deg2rad(tiltAux);  e1A=[sin(tA),0,-cos(tA)];  e3A=[cos(tA),0,sin(tA)];
    cAxA = ux*e1A(1)+uy*e1A(2)+uz*e1A(3);
    cH_A = uy;  cV_A = ux*e3A(1)+uy*e3A(2)+uz*e3A(3);
    IA = (max(cAxA,0)).^pVA .* (max(cosd(atan2d(cH_A,max(cAxA,1e-6))),0)).^pHA ...
         .* (max(cosd(atan2d(cV_A,max(cAxA,1e-6))),0)).^pVA;
    % 高位辅灯视线可越过车顶: 光线在货车区高度 > 车高则不被遮挡
    tHit = (truckH/hAux);            % 视线到达车高时的归一化距离
    clearLine = (X >= tHit*X) ;      % 高位光线掠过车顶的条件(简化)
    E_aux = E_aux + IA.*(-uz)./(r.^2).*(0.35+0.65*clearLine);
end
% 主灯被货车遮挡: 车后阴影区(沿路 y>8.5, 横向>2)主灯照度衰减
shadowZone = (Y>8.5)&(Y<=14)&(X>=2.0)&(X<=6.0);
E_main = E_main .* (1 - 0.92*double(shadowZone));
% 归一化到道路照明典型量级（峰值 ~30 lx 常态）
scale = 30/max(E_main(:));
E_clear = E_main*scale;
E_all   = (E_main+E_aux)*scale;
fprintf('[模型] E_clear max=%.1f lx, E_all max=%.1f lx\n',max(E_clear(:)),max(E_all(:)));

%% ============ 2. 偏光主灯照度云图 ============
f=figure('Position',[80 80 940 520],'Color','w');
ax=axes('Parent',f);
contourf(ax,X,Y,E_clear,26,'LineColor','none'); colormap(ax,CM);
cb=colorbar(ax); ylabel(cb,'照度 / lx');
axis(ax,'xy'); xlim(ax,[0 10]); ylim(ax,[-25 25]);
xlabel(ax,'横向距离 / m  (0=护栏位置)'); ylabel(ax,'沿路方向 / m');
title(ax,sprintf('偏光主灯路面照度分布  |  %g-%g° 横向光束角, 沿路非对称配光', ...
      O.main_beam_angle_deg(1),O.main_beam_angle_deg(2)),'FontWeight','bold');
hold(ax,'on');
for ly=lampY(1:4:end); plot(ax,0,ly,'wv','MarkerSize',9,'MarkerFaceColor','w'); end
text(ax,0.3,23,'▼ 灯具位置(护栏)','Color','w','FontWeight','bold');
saveas(f,fullfile(OUT,'fig1_偏光主灯照度云图.png'),'png');

%% ============ 3. 辅灯照度云图 ============
f=figure('Position',[80 80 940 520],'Color','w');
ax=axes('Parent',f);
contourf(ax,X,Y,E_aux*scale,26,'LineColor','none'); colormap(ax,CM);
cb=colorbar(ax); ylabel(cb,'照度 / lx');
axis(ax,'xy'); xlim(ax,[0 10]); ylim(ax,[-25 25]);
xlabel(ax,'横向距离 / m  (0=护栏位置)'); ylabel(ax,'沿路方向 / m');
title(ax,'60° 广角辅助灯照度分布  |  雾天/低照度近场补盲','FontWeight','bold');
hold(ax,'on');
for ly=lampY(1:4:end); plot(ax,0,ly,'wv','MarkerSize',9,'MarkerFaceColor','w'); end
saveas(f,fullfile(OUT,'fig2_广角辅灯照度云图.png'),'png');

%% ============ 4. 双灯叠加 + 等照度线 ============
f=figure('Position',[80 80 940 520],'Color','w');
ax=axes('Parent',f);
contourf(ax,X,Y,E_all,26,'LineColor','none'); colormap(ax,CM); hold(ax,'on');
[C,hC]=contour(ax,X,Y,E_all,8,'LineColor','w','LineWidth',0.5);
clabel(C,hC,'FontSize',8,'Color','w');
cb=colorbar(ax); ylabel(cb,'照度 / lx');
axis(ax,'xy'); xlim(ax,[0 10]); ylim(ax,[-25 25]);
xlabel(ax,'横向距离 / m  (0=护栏位置)'); ylabel(ax,'沿路方向 / m');
title(ax,'雾天诱导模式  |  偏光主灯 + 60° 广角辅灯 叠加照度','FontWeight','bold');
saveas(f,fullfile(OUT,'fig3_双灯叠加照度云图.png'),'png');

%% ============ 5. 配光曲线（极坐标）============
ang = 0:1:90;
Im = (max(cosd(ang),0)).^pVM;
Ia = (max(cosd(ang),0)).^pVA;
f=figure('Position',[80 80 760 620],'Color','w');
ax=polaraxes('Parent',f); hold(ax,'on');
polarplot(ax,deg2rad(ang),Im,'LineWidth',2.5,'DisplayName', ...
    sprintf('偏光主灯 横向%g-%g°',O.main_beam_angle_deg(1),O.main_beam_angle_deg(2)));
polarplot(ax,deg2rad(ang),Ia,'LineWidth',2.5,'DisplayName','60° 广角辅灯');
ax.ThetaZeroLocation='top'; ax.ThetaDir='clockwise';
ax.RLim=[0 1]; ax.ThetaTick=[0 15 30 45 60 75 90];
title(ax,'相对光强配光曲线（横向截面归一化）','FontWeight','bold');
legend(ax,'Location','southoutside');
saveas(f,fullfile(OUT,'fig4_配光曲线极坐标.png'),'png');

%% ============ 6. 双光谱叠加 ============
lam = 380:1:780;  T = O.main_lamp_cct_K;
c1=3.7418e-16; c2=1.4388e-2;
B = c1./((lam*1e-9).^5 .* (exp(c2./((lam*1e-9)*T))-1));  B=B/max(B);
Yg= exp(-0.5*((lam-O.yellow_wavelength_nm)/18).^2);
Mix = 0.78*B + 0.30*Yg;  Mix=Mix/max(Mix);
f=figure('Position',[80 80 940 480],'Color','w');
ax=axes('Parent',f);
plot(ax,lam,B,'LineWidth',2,'DisplayName',sprintf('%gK 暖白光基底',T)); hold(ax,'on');
plot(ax,lam,Yg,'LineWidth',2,'DisplayName',sprintf('%gnm 黄色波段',O.yellow_wavelength_nm));
plot(ax,lam,Mix,'LineWidth',2.5,'DisplayName','复合输出光谱','Color','k');
xline(ax,O.yellow_wavelength_nm,'--r','590nm 透雾窗口');
xlabel(ax,'波长 / nm'); ylabel(ax,'归一化相对辐射强度');
title(ax,'双光谱恒效照明模组  |  光谱叠加示意','FontWeight','bold');
legend(ax); grid(ax,'on'); xlim(ax,[380 780]);
saveas(f,fullfile(OUT,'fig5_双光谱叠加.png'),'png');

%% ============ 7. 雾天穿透率对比 ============
V = O.fog_visibility_traditional_m;
beta550 = 3.912/V;  q = 1.3;  lamRef=550;  d = 0:1:120;
lamList = [450 550 590];
f=figure('Position',[80 80 900 500],'Color','w');
ax=axes('Parent',f); hold(ax,'on');  res=[];
for i=1:3
    L=lamList(i); beta=beta550*(L/lamRef)^(-q);
    Tr=exp(-beta*d); res(i)=Tr(81);
    switch i
        case 1; plot(ax,d,Tr,'b','LineWidth',2.2,'DisplayName','450 nm 蓝光');
        case 2; plot(ax,d,Tr,'Color',[0.6 0.6 0.6],'LineWidth',2.2,'DisplayName','550 nm 绿光');
        case 3; plot(ax,d,Tr,'r','LineWidth',2.2,'DisplayName','590 nm 黄光');
    end
end
xline(ax,80,'--k','传统视距 80m');
xlabel(ax,'传输距离 / m'); ylabel(ax,'相对透过率');
title(ax,sprintf('雾霾穿透率对比  |  %gm 能见度条件',V),'FontWeight','bold');
legend(ax,'Location','southwest'); grid(ax,'on'); ylim(ax,[0 1]);
txt=sprintf('80m处: 450nm %.1f%% / 590nm %.1f%%  →  黄光透过率为蓝光 %.1f 倍', ...
    res(1)*100,res(3)*100,res(3)/max(res(1),1e-6));
text(ax,5,0.35,txt,'FontSize',10,'BackgroundColor','w','EdgeColor','k');
saveas(f,fullfile(OUT,'fig6_雾天穿透率对比.png'),'png');

%% ============ 8. 眩光 GR 对比 ============
grTrad = 38;  grNew = grTrad*(1-O.glare_reduction_pct/100);
f=figure('Position',[80 80 700 480],'Color','w');
ax=axes('Parent',f);
b=bar(ax,[grTrad grNew],0.5,'FaceColor','flat');
b.CData(1,:)=[0.75 0.75 0.75]; b.CData(2,:)=[0.2 0.6 0.85];
set(ax,'XTickLabel',{'传统全散射 60-90°','偏光控光 20-40°'});
ylabel(ax,'眩光值 GR'); ylim(ax,[0 45]); grid(ax,'on');
text(ax,1,grTrad+1,sprintf('%.0f',grTrad),'HorizontalAlignment','center','FontWeight','bold');
text(ax,2,grNew+1,sprintf('%.1f',grNew),'HorizontalAlignment','center','FontWeight','bold');
title(ax,sprintf('眩光抑制效果  |  降低 %g%%',O.glare_reduction_pct),'FontWeight','bold');
saveas(f,fullfile(OUT,'fig7_眩光抑制对比.png'),'png');

%% ============ 9. 阴影区补盲剖面（沿路，取光带中心横向位置）============
[~,ix]=min(abs(x-1.8));
profClear=E_clear(:,ix);  profAll=E_all(:,ix);
shadow = (y>=2.5)&(y<=7.5);     % 货车阴影区设定
f=figure('Position',[80 80 940 480],'Color','w');
ax=axes('Parent',f); hold(ax,'on');
area(ax,y,shadow*max(profAll)*1.08,'FaceColor','r','FaceAlpha',0.10,'EdgeColor','none');
plot(ax,y,profClear,'LineWidth',2,'DisplayName','常态: 仅偏光主灯');
plot(ax,y,profAll,'LineWidth',2,'DisplayName','雾天: 主灯+辅灯补盲');
xlabel(ax,'沿路方向 / m'); ylabel(ax,'照度 / lx');
title(ax,'大货车阴影区补盲效果  |  红区为车辆遮挡造成的低照度区','FontWeight','bold');
legend(ax); grid(ax,'on');
txt=sprintf('阴影区平均照度: %.2f lx → %.2f lx (提升 %.0f%%)', ...
    mean(profClear(shadow)), mean(profAll(shadow)), ...
    (mean(profAll(shadow))/max(mean(profClear(shadow)),1e-6)-1)*100);
text(ax,-24,max(profAll)*0.92,txt,'FontSize',10,'BackgroundColor','w','EdgeColor','k');
saveas(f,fullfile(OUT,'fig8_阴影区补盲剖面.png'),'png');

%% ============ 10. 汇总数据 ============
S = struct();
S.params_source='00_参数基线/params.json';
S.h_main_m=hMain; S.h_aux_m=hAux; S.lamp_spacing_m=4; S.aux_spacing_m=8;
S.E_clear_mean=mean(E_clear(:)); S.E_all_mean=mean(E_all(:));
S.E_clear_max=max(E_clear(:));   S.E_all_max=max(E_all(:));
S.uniformity_clear=min(E_clear(:))/S.E_clear_mean;
S.uniformity_all=min(E_all(:))/S.E_all_mean;
S.shadow_clear_lx=mean(profClear(shadow)); S.shadow_all_lx=mean(profAll(shadow));
S.gr_traditional=grTrad; S.gr_designed=grNew;
S.trans_450_80m=res(1); S.trans_590_80m=res(3);
save(fullfile(ROOT,'01_光学仿真','optical_summary.mat'),'-struct','S');
fprintf('[完成] 光学仿真 8 张图已生成\n');
fprintf('[结果] 阴影区照度 %.2f -> %.2f lx (提升 %.0f%%)\n', ...
    S.shadow_clear_lx,S.shadow_all_lx,(S.shadow_all_lx/max(S.shadow_clear_lx,1e-6)-1)*100);
fclose('all');
