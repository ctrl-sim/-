%% 智眸澄光 —— 车流/气象/照明 协同自适应控制仿真
% 输入: 侧向毫米波雷达(车流量/车速/占用率) + PM2.5 + 光照
% 控制: 四级调光状态机 + 雾天诱导模式
% 参数来自 00_参数基线/params.json (grading / coordination_control)
% 输出: figures/*.png + control_summary.mat + control_log.csv
clear; close all; clc;

ROOT = 'E:\复杂工况下高速公路光储协调智能安全照明调控系统\竞赛成果包';
PF   = fullfile(ROOT,'00_参数基线','params.json');
OUT  = fullfile(ROOT,'02_协同控制仿真','figures');
if ~exist(OUT,'dir'); mkdir(OUT); end
P = jsondecode(fileread(PF));
C = P.coordination_control;
G = C.grading;

set(groot,'DefaultAxesFontName','Microsoft YaHei');
set(groot,'DefaultTextFontName','Microsoft YaHei');
set(groot,'DefaultAxesFontSize',11);
set(groot,'DefaultAxesLineWidth',1.0);

%% ============ 1. 构造 24h 场景输入 ============
t = 0:0.1:24;                       % 10 min 步长
n = numel(t);
% 车流量(辆/h): 双峰通勤 + 夜间稀疏
flow = 120 + 820*exp(-((t-8.2)/1.6).^2) + 950*exp(-((t-18.5)/2.0).^2) ...
             + 260*exp(-((t-13)/3.0).^2);
flow = max(flow, 30);
% 平均车速(km/h): 高峰下降
speed = 110 - 45*exp(-((t-8.2)/1.4).^2) - 50*exp(-((t-18.5)/1.8).^2);
% 车道占用率(%): 与车流量正相关, 饱和
occ = 100*flow./(flow+900);
% 环境光照(lx): 昼夜正弦
illum = 800*max(0,sin((t-6)/24*2*pi));
% PM2.5(ug/m3): 清晨雾团 + 傍晚扬尘事件
pm = 45 + 130*exp(-((t-6.5)/1.1).^2) + 95*exp(-((t-19)/0.9).^2);
pm = pm + 8*randn(1,n);  pm = max(pm, 10);

pmThr = P.optics.pm25_trigger_ug_m3;   % 150
timeout = C.timeout_no_vehicle_s/3600; % 300s -> 0.0833h

%% ============ 2. 分级调光状态机 ============
mode = zeros(1,n);      % 0节能 1标准 2高功率 3雾天诱导
pmain = zeros(1,n); paux = zeros(1,n);
noVehicleDur = 0;
for k=1:n
    % 自然光充足: 灯具关闭
    if illum(k) > 200
        mode(k)=0; pmain(k)=0; paux(k)=0; noVehicleDur=0; continue;
    end
    % 雾天诱导优先
    if pm(k) >= pmThr
        mode(k)=3;  pmain(k)=100+G(4).main_power_pct*0;  pmain(k)=G(4).main_power_pct; paux(k)=G(4).aux_power_pct;
    elseif flow(k) > 700 || occ(k) > 55
        mode(k)=2;  pmain(k)=G(3).main_power_pct; paux(k)=G(3).aux_power_pct;
    elseif flow(k) > 180
        mode(k)=1;  pmain(k)=G(2).main_power_pct; paux(k)=G(2).aux_power_pct;
    else
        noVehicleDur = noVehicleDur + 0.1;
        if noVehicleDur >= timeout
            mode(k)=0; pmain(k)=G(1).main_power_pct; paux(k)=G(1).aux_power_pct;
        else
            mode(k)=1; pmain(k)=G(2).main_power_pct; paux(k)=G(2).aux_power_pct;
        end
    end
    if flow(k) > 180; noVehicleDur = 0; end
end

% 功率(标幺, 主灯100%=1.0 辅灯100%=0.4)
Pnorm = pmain/100*1.0 + paux/100*0.4;
% 传统定时照明: 夜间全功率, 白天关闭
trad = double(illum < 100)*1.0;

%% ============ 3. 图1: 雷达感知输入 ============
f=figure('Position',[80 80 1100 720],'Color','w');
ax=axes('Parent',f);
yyaxis(ax,'left');
plot(ax,t,flow,'b-','LineWidth',1.8); ylabel(ax,'车流量 / 辆·h^{-1}');
hold(ax,'on');
plot(ax,t,speed,'Color',[0.2 0.65 0.3],'LineWidth',1.6);
yyaxis(ax,'right');
plot(ax,t,occ,'r-','LineWidth',1.5); ylabel(ax,'车道占用率 / %','Color','r'); ylim(ax,[0 100]);
xlabel(ax,'时间 / h'); grid(ax,'on'); xlim(ax,[0 24]);
title(ax,'侧向毫米波雷达感知输入  |  车流量 · 车速 · 车道占用率','FontWeight','bold');
legend(ax,'车流量','平均车速','占用率','Location','northwest');
saveas(f,fullfile(OUT,'fig1_雷达感知输入.png'),'png');

%% ============ 4. 图2: 气象输入与雾天触发 ============
f=figure('Position',[80 80 1100 560],'Color','w');
ax=axes('Parent',f);
plot(ax,t,pm,'Color',[0.55 0.35 0.2],'LineWidth',2); hold(ax,'on');
plot(ax,t,illum,'Color',[0.95 0.75 0.15],'LineWidth',1.6);
yline(ax,pmThr,'r--',sprintf('PM2.5 阈值 %g',pmThr),'LineWidth',1.5);
xlabel(ax,'时间 / h'); ylabel(ax,'PM2.5 / μg·m^{-3}   ·   光照 / lx');
title(ax,'气象与光照输入  |  PM2.5 超阈值触发雾天诱导模式','FontWeight','bold');
legend(ax,'PM2.5浓度','环境光照'); grid(ax,'on'); xlim(ax,[0 24]);
saveas(f,fullfile(OUT,'fig2_气象输入与阈值.png'),'png');

%% ============ 5. 图3: 调光状态机模式切换 ============
f=figure('Position',[80 80 1100 560],'Color','w');
ax=axes('Parent',f);
cmap=[0.25 0.75 0.45; 0.3 0.6 0.9; 0.95 0.55 0.2; 0.85 0.25 0.25];
for m=0:3
    idx=(mode==m);
    stairs(ax,t,idx*(m+0.5),'LineWidth',2.5,'Color',cmap(m+1,:)); hold(ax,'on');
end
set(ax,'YTick',0.5:3.5,'YTickLabel',{'0 节能','1 标准','2 高功率','3 雾天诱导'});
xlabel(ax,'时间 / h'); ylabel(ax,'调光模式'); xlim(ax,[0 24]); grid(ax,'on');
title(ax,'分级调光状态机  |  24h 模式切换时序','FontWeight','bold');
saveas(f,fullfile(OUT,'fig3_模式切换时序.png'),'png');

%% ============ 6. 图4: 功率曲线 ============
f=figure('Position',[80 80 1100 560],'Color','w');
ax=axes('Parent',f);
plot(ax,t,Pnorm,'b-','LineWidth',2,'DisplayName','本系统 自适应调光'); hold(ax,'on');
plot(ax,t,trad,'Color',[0.6 0.6 0.6],'LineWidth',1.8,'DisplayName','传统 定时照明');
plot(ax,t,pmain/100,'Color',[0.95 0.6 0.1],'LineWidth',1.2,'DisplayName','主灯功率占比');
xlabel(ax,'时间 / h'); ylabel(ax,'归一化功率 (主灯满载=1.0)');
title(ax,'功率输出曲线  |  按需照明 vs 传统定时','FontWeight','bold');
legend(ax,'Location','northwest'); grid(ax,'on'); xlim(ax,[0 24]); ylim(ax,[0 1.3]);
saveas(f,fullfile(OUT,'fig4_功率输出曲线.png'),'png');

%% ============ 7. 图5: 能耗对比 ============
dt=0.1;
Esys=sum(Pnorm)*dt;  Etrad=sum(trad)*dt;
saving=(1-Esys/Etrad)*100;
f=figure('Position',[80 80 760 520],'Color','w');
ax=axes('Parent',f);
b=bar(ax,[Etrad Esys],0.5,'FaceColor','flat');
b.CData(1,:)=[0.65 0.65 0.65]; b.CData(2,:)=[0.2 0.65 0.85];
set(ax,'XTickLabel',{'传统定时照明','本系统自适应'});
ylabel(ax,'日能耗 / 标幺·时'); grid(ax,'on');
text(ax,1,Etrad+0.5,sprintf('%.1f',Etrad),'HorizontalAlignment','center','FontWeight','bold');
text(ax,2,Esys+0.5,sprintf('%.1f',Esys),'HorizontalAlignment','center','FontWeight','bold');
title(ax,sprintf('日均能耗对比  |  节能率 %.1f%%',saving),'FontWeight','bold');
saveas(f,fullfile(OUT,'fig5_能耗对比.png'),'png');

%% ============ 8. 图6: 雾天模式响应特写 ============
sel=(t>=5)&(t<=8);
f=figure('Position',[80 80 1100 560],'Color','w');
ax=axes('Parent',f);
plot(ax,t(sel),pm(sel),'Color',[0.55 0.35 0.2],'LineWidth',2); hold(ax,'on');
yyaxis(ax,'right');
plot(ax,t(sel),paux(sel),'r-','LineWidth',2);
plot(ax,t(sel),pmain(sel),'b-','LineWidth',1.6);
ylabel(ax,'功率占比 / %'); xlabel(ax,'时间 / h');
yyaxis(ax,'left'); ylabel(ax,'PM2.5 / μg·m^{-3}');
title(ax,'雾天诱导模式响应  |  PM2.5 越限 → 黄光增强 + 辅灯补盲','FontWeight','bold');
grid(ax,'on'); legend(ax,'PM2.5','辅灯功率','主灯功率','Location','northwest');
saveas(f,fullfile(OUT,'fig6_雾天模式响应.png'),'png');

%% ============ 9. 导出数据与汇总 ============
T=table(t',flow',speed',occ',illum',pm',mode',pmain',paux',Pnorm',trad', ...
    'VariableNames',{'time_h','flow_veh_h','speed_kmh','occupancy_pct', ...
    'illuminance_lx','pm25_ug_m3','mode','main_power_pct','aux_power_pct', ...
    'norm_power','traditional_power'});
writetable(T,fullfile(ROOT,'02_协同控制仿真','control_log.csv'));
S=struct(); S.energy_system=Esys; S.energy_traditional=Etrad; S.saving_pct=saving;
S.mode_counts=arrayfun(@(m)sum(mode==m),0:3);
S.pm_threshold=pmThr; S.timeout_s=C.timeout_no_vehicle_s;
save(fullfile(ROOT,'02_协同控制仿真','control_summary.mat'),'-struct','S');
fprintf('[完成] 协同控制仿真 6 张图 + 日志已生成\n');
fprintf('[结果] 日能耗 %.1f -> %.1f, 节能率 %.1f%%, 模式分布 %s\n', ...
    Etrad,Esys,saving,mat2str(S.mode_counts));
fclose('all');
