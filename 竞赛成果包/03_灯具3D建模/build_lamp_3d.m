%% 智眸澄光 —— 灯具参数化三维建模与渲染
% 生成: 装配图/爆炸图/侧视配光示意/棱镜特写 (PNG) + 各部件 STL (SolidWorks可打开)
% 几何为本项目设计值(proposed), 依据说明书: 双光源模组/阶梯棱镜/40°安装倾角
clear; close all; clc;

ROOT = 'E:\复杂工况下高速公路光储协调智能安全照明调控系统\竞赛成果包';
OUT  = fullfile(ROOT,'03_灯具3D建模');
FIG  = fullfile(OUT,'figures');
STL  = fullfile(OUT,'stl');
if ~exist(FIG,'dir'); mkdir(FIG); end
if ~exist(STL,'dir'); mkdir(STL); end

%% 部件配色
C.shell   = [0.16 0.30 0.45];
C.heat    = [0.32 0.36 0.42];
C.prism   = [0.25 0.78 0.82];
C.warmled = [1.00 0.86 0.45];
C.yellow  = [1.00 0.68 0.10];
C.lens    = [0.85 0.92 1.00];
C.bracket = [0.55 0.58 0.62];

%% ============ 1. 构建各部件网格 ============
parts = struct('name',{},'V',{},'F',{},'color',{});

% 主壳体 (长320 x 宽130 x 高70 mm) —— 流线型用两段箱体叠加近似
[V,F] = boxMesh(-40,0,45, 240,130,70);
parts(end+1)=struct('name','主壳体','V',V,'F',F,'color',C.shell);
[V,F] = boxMesh(90,0,25, 80,110,35);
parts(end+1)=struct('name','前端出光腔','V',V,'F',F,'color',C.shell);

% 散热鳍片 (顶部 10 片)
[xh,fh] = deal([]);  Vh=zeros(0,3); Fh=zeros(0,3);
for i=1:10
    fx=-140+(i-1)*28;
    [v,f]=boxMesh(fx,0,88, 6,120,22);
    Fh=cat(1,Fh,f+size(Vh,1)); Vh=cat(1,Vh,v);
end
parts(end+1)=struct('name','散热鳍片阵列','V',Vh,'F',Fh,'color',C.heat);

% 阶梯型非对称棱镜阵列 (8 级台阶) —— 核心光学件
Vp=zeros(0,3); Fp=zeros(0,3);
for i=1:8
    px=60+(i-1)*11;
    [v,f]=wedgeMesh(px, 0, 8, 10,120, 6+(i-1)*2);
    Fp=cat(1,Fp,f+size(Vp,1)); Vp=cat(1,Vp,v);
end
parts(end+1)=struct('name','阶梯型非对称棱镜阵列','V',Vp,'F',Fp,'color',C.prism);

% 双光谱 LED 模组: 2700K 暖白(6颗) + 590nm 黄光(4颗)
Vw=zeros(0,3); Fw=zeros(0,3);
for i=1:6
    [v,f]=cylMesh(-130+i*30, -30, 8, 11, 2.5, 12);
    Fw=cat(1,Fw,f+size(Vw,1)); Vw=cat(1,Vw,v);
end
parts(end+1)=struct('name','2700K暖白LED阵列','V',Vw,'F',Fw,'color',C.warmled);
Vy=zeros(0,3); Fy=zeros(0,3);
for i=1:4
    [v,f]=cylMesh(-110+i*40, 30, 8, 13, 2.5, 12);
    Fy=cat(1,Fy,f+size(Vy,1)); Vy=cat(1,Vy,v);
end
parts(end+1)=struct('name','590nm黄光LED阵列','V',Vy,'F',Fy,'color',C.yellow);

% 60° 广角辅助灯模组 (透镜)
[Vl,Fl]=cylMesh(100,0,-8, 34, 10, 24);
parts(end+1)=struct('name','60度广角辅助灯透镜','V',Vl,'F',Fl,'color',C.lens);

% 护栏安装支架 (L型 + 夹片)
Vb=zeros(0,3); Fb=zeros(0,3);
[v,f]=boxMesh(-40,95,-10, 180,12,60);  Fb=cat(1,Fb,f+size(Vb,1)); Vb=cat(1,Vb,v);
[v,f]=boxMesh(-40,120,-32, 180,10,18); Fb=cat(1,Fb,f+size(Vb,1)); Vb=cat(1,Vb,v);
parts(end+1)=struct('name','护栏安装支架','V',Vb,'F',Fb,'color',C.bracket);

fprintf('[建模] 部件数=%d, 三角面总数=%d\n',numel(parts),sum(arrayfun(@(p)size(p.F,1),parts)));

%% ============ 2. 渲染函数 ============
renderParts = @(ax,info,explode) renderAssembly(ax,parts,info,explode);

% 图1: 装配等轴测图
f=figure('Position',[80 80 1100 800],'Color','w');
ax=axes('Parent',f); renderParts(ax,'装配等轴测视图',0);
saveas(f,fullfile(FIG,'lamp_1_装配等轴测.png'),'png');

% 图2: 爆炸图
f=figure('Position',[80 80 1100 800],'Color','w');
ax=axes('Parent',f); renderParts(ax,'爆炸视图（各功能模组分解）',1);
saveas(f,fullfile(FIG,'lamp_2_爆炸图.png'),'png');

% 图3: 侧视 + 40°安装倾角标注
f=figure('Position',[80 80 1100 700],'Color','w');
ax=axes('Parent',f); renderParts(ax,'侧视图（展示40°安装倾角与偏光投射方向）',0);
view(ax,0,0); camlight(ax,'headlight'); lighting(ax,'gouraud');
hold(ax,'on');
plot3(ax,[-200 200],[0 0],[-40 40],'r--','LineWidth',2);
text(ax,150,0,55,'40° 安装倾角','Color','r','FontWeight','bold');
plot3(ax,[140 320],[0 0],[15 -70],'m-','LineWidth',2);
text(ax,300,0,-60,'偏光投射方向 20-40°','Color','m','FontWeight','bold');
saveas(f,fullfile(FIG,'lamp_3_侧视配光示意.png'),'png');

% 图4: 棱镜阵列特写
f=figure('Position',[80 80 1000 700],'Color','w');
ax=axes('Parent',f);
for i=3:3
    p=parts(i); patch('Parent',ax,'Faces',p.F,'Vertices',p.V, ...
        'FaceColor',p.color,'EdgeColor','k','LineWidth',0.3); hold(ax,'on');
end
axis(ax,'equal'); grid(ax,'on'); box(ax,'on');
xlabel(ax,'X / mm'); ylabel(ax,'Y / mm'); zlabel(ax,'Z / mm');
title(ax,'阶梯型非对称棱镜阵列（8级台阶）特写','FontWeight','bold');
view(ax,-35,30); camlight(ax,'headlight'); lighting(ax,'gouraud');
saveas(f,fullfile(FIG,'lamp_4_棱镜阵列特写.png'),'png');

%% ============ 3. 导出 STL ============
allV=zeros(0,3); allF=zeros(0,3);
for i=1:numel(parts)
    p=parts(i);
    safeName=regexprep(p.name,'[^a-zA-Z0-9]','_');
    writeSTL(fullfile(STL,['part' num2str(i) '_' safeName '.stl']),p.V,p.F);
    allF=cat(1,allF,p.F+size(allV,1)); allV=cat(1,allV,p.V);
end
writeSTL(fullfile(STL,'lamp_assembly.stl'),allV,allF);
fprintf('[完成] 3D 渲染 4 张 + STL %d 个 -> %s\n',numel(parts)+1,STL);

%% ============ 局部函数 ============
function renderAssembly(ax,parts,titleStr,explode)
    for i=1:numel(parts)
        p=parts(i); V=p.V;
        if explode
            off=(i-4)*[28 0 14];
            V=V+repmat(off,size(V,1),1);
        end
        patch('Parent',ax,'Faces',p.F,'Vertices',V,'FaceColor',p.color, ...
            'EdgeColor','none','FaceAlpha',0.96); hold(ax,'on');
    end
    axis(ax,'equal'); grid(ax,'on'); box(ax,'on');
    xlabel(ax,'X / mm'); ylabel(ax,'Y / mm'); zlabel(ax,'Z / mm');
    title(ax,titleStr,'FontWeight','bold');
    view(ax,-38,26); camlight(ax,'headlight'); lighting(ax,'gouraud');
    legend(ax,{parts.name},'Location','eastoutside','FontSize',8);
end

function [V,F]=boxMesh(cx,cy,cz,L,W,H)
    V=[cx-L/2 cy-W/2 cz-H/2; cx+L/2 cy-W/2 cz-H/2; ...
       cx+L/2 cy+W/2 cz-H/2; cx-L/2 cy+W/2 cz-H/2; ...
       cx-L/2 cy-W/2 cz+H/2; cx+L/2 cy-W/2 cz+H/2; ...
       cx+L/2 cy+W/2 cz+H/2; cx-L/2 cy+W/2 cz+H/2];
    F=[1 2 3; 1 3 4; 5 7 6; 5 8 7; 1 5 6; 1 6 2; ...
       2 6 7; 2 7 3; 3 7 8; 3 8 4; 4 8 5; 4 5 1];
end

function [V,F]=wedgeMesh(cx,cy,cz,L,W,H)
    % 阶梯棱镜楔形: x方向三角截面, y方向拉伸
    V=[cx-L/2 cy-W/2 cz; cx+L/2 cy-W/2 cz; cx-L/2 cy-W/2 cz+H; ...
       cx-L/2 cy+W/2 cz; cx+L/2 cy+W/2 cz; cx-L/2 cy+W/2 cz+H];
    F=[1 2 3; 4 6 5; 1 4 5; 1 5 2; 2 5 6; 2 6 3; 3 6 4; 3 4 1];
end

function [V,F]=cylMesh(cx,cy,cz,R,H,N)
    V=zeros(2*N,3); F=zeros(2*N,3);
    for k=1:N
        th=2*pi*(k-1)/N;
        V(k,:)=[cx+R*cos(th) cy+R*sin(th) cz];
        V(N+k,:)=[cx+R*cos(th) cy+R*sin(th) cz+H];
    end
    k=0;
    for i=1:N
        j=mod(i,N)+1;
        k=k+1; F(k,:)=[i j N+j];
        k=k+1; F(k,:)=[i N+j N+i];
        k=k+1; F(k,:)=[N+i N+j j];
        k=k+1; F(k,:)=[N+i j i];
    end
    F=F(1:k,:);
end

function writeSTL(path,V,F)
    fid=fopen(path,'wb');
    fwrite(fid,zeros(80,1,'uint8'));
    fwrite(fid,size(F,1),'uint32');
    for i=1:size(F,1)
        p1=V(F(i,1),:); p2=V(F(i,2),:); p3=V(F(i,3),:);
        nv=cross(p2-p1,p3-p1); nn=norm(nv); if nn>0; nv=nv/nn; end
        fwrite(fid,nv,'float32');
        fwrite(fid,p1,'float32'); fwrite(fid,p2,'float32'); fwrite(fid,p3,'float32');
        fwrite(fid,uint16(0),'uint16');
    end
    fclose(fid);
end
