# -*- coding: utf-8 -*-
"""PCB 专业渲染图（读取 build_pcb 的器件/网络数据）"""
from build_pcb import *
import matplotlib
matplotlib.use('Agg')
import matplotlib.pyplot as plt
from matplotlib import font_manager
from matplotlib.patches import Rectangle, FancyBboxPatch, Circle
import numpy as np

# 显式加载 Windows 中文字体
font_manager.fontManager.addfont(r'C:\Windows\Fonts\msyh.ttc')
font_manager.fontManager.addfont(r'C:\Windows\Fonts\simhei.ttf')
plt.rcParams['font.sans-serif'] = ['Microsoft YaHei','SimHei','DejaVu Sans']
plt.rcParams['axes.unicode_minus'] = False

def draw_board(ax, style='top'):
    ax.set_facecolor('#0f1a24' if style=='dark3d' else '#eef3f5')
    # 板框
    ax.add_patch(Rectangle((0,0),BW,BH,facecolor='#14342b' if style=='dark3d' else '#f7faf8',
                 edgecolor='#7ec8a0',linewidth=2.4,zorder=0))
    # 铜箔走线（简化拓扑连线）
    for ni,(nm,pins) in enumerate(nets):
        coords=[]
        for pn in pins:
            r=pn.split('.')[0]
            m=[q for q in parts if q[0]==r]
            if m: coords.append((m[0][2],m[0][3]))
        c=['#d4a017','#e74c3c','#3498db','#2ecc71','#9b59b6','#f39c12'][ni%6]
        for a,b in zip(coords,coords[1:]):
            ax.plot([a[0],b[0]],[a[1],b[1]],color=c,lw=1.7,alpha=0.8,zorder=2,
                    solid_capstyle='round',solid_joinstyle='round')
            for px,py in (a,b):
                ax.add_patch(Circle((px,py),0.5,facecolor=c,zorder=3))
    # 器件
    for ref,val,x,y,w,h,npin,col,desc in parts:
        if style=='silk':
            ax.add_patch(Rectangle((x-w/2,y-h/2),w,h,facecolor='none',
                                   edgecolor='white',linewidth=1.0,zorder=3))
            ax.text(x,y,ref,ha='center',va='center',color='white',fontsize=5.3,zorder=4)
        else:
            ax.add_patch(FancyBboxPatch((x-w/2,y-h/2),w,h,
                         boxstyle='round,pad=0.3,rounding_size=0.8',
                         facecolor=col,edgecolor='#0b1a2e' if style!='dark3d' else '#061018',
                         linewidth=1.2,alpha=0.97,zorder=3))
            per=max(1,math.ceil(npin/2))
            for i in range(min(npin,12)):
                row=i//2; c=i%2
                px=(-w/2-0.9) if c==0 else (w/2+0.9)
                py=(-h/2+(row+1)*h/(per+1))
                ax.add_patch(Rectangle((x+px-0.3,y+py-0.18),0.6,0.36,
                             facecolor='#d9b64a',edgecolor='none',zorder=4))
            ax.text(x,y,ref,ha='center',va='center',
                    color='white' if style=='dark3d' else '#0b1a2e',
                    fontsize=6.0,fontweight='bold',zorder=5)
            ax.text(x,y-h/2-2.4,val,ha='center',va='top',
                    color='#9fd3c7' if style=='dark3d' else '#2c3e50',fontsize=5.0,zorder=5)
    # 安装孔
    for hx,hy in [(3,3),(97,3),(3,67),(97,67)]:
        ax.add_patch(Circle((hx,hy),1.6,facecolor='#c0c0c0',edgecolor='#555',lw=0.8,zorder=4))
        ax.add_patch(Circle((hx,hy),0.7,facecolor='#14342b' if style=='dark3d' else '#eef3f5',zorder=5))
    ax.text(0.6,68.3,'ZhiMou ChengGuang  |  Control Unit Rev.A',
            color='#7ec8a0' if style=='dark3d' else '#2c3e50',fontsize=6.5,fontweight='bold')
    ax.set_xlim(-5,BW+5); ax.set_ylim(-5,BH+6)
    ax.set_aspect('equal'); ax.axis('off')

fig,axs=plt.subplots(1,2,figsize=(18,7.5))
draw_board(axs[0],'top');  axs[0].set_title('顶层布局 + 铜箔走线（对应 KiCad 工程）',fontsize=13,fontweight='bold')
draw_board(axs[1],'dark3d'); axs[1].set_title('深色展示视图（答辩投影优化）',fontsize=13,fontweight='bold')
plt.tight_layout(); fig.savefig(os.path.join(FIG,'pcb_1_顶层布局.png'),dpi=170,facecolor='w'); plt.close(fig)

fig,ax=plt.subplots(figsize=(13,9))
draw_board(ax,'silk'); ax.set_title('丝印层 / 器件位号图',fontsize=14,fontweight='bold')
plt.tight_layout(); fig.savefig(os.path.join(FIG,'pcb_2_丝印层.png'),dpi=170,facecolor='#1b2a1b'); plt.close(fig)

fig,ax=plt.subplots(figsize=(14,8))
ax.set_xlim(0,14); ax.set_ylim(0,8); ax.axis('off'); ax.set_facecolor('#f4f8fb')
blocks=[
 (0.5,5.4,2.6,1.5,'感知输入','光照 / PM2.5\n毫米波雷达','#3498db'),
 (4.0,5.4,2.6,1.5,'主控决策','STM32F103\n分级调光算法','#2b3a67'),
 (7.5,5.4,2.6,1.5,'执行输出','双路恒流驱动\n继电器切换','#d35400'),
 (11.0,5.4,2.4,1.5,'照明模组','2700K 主灯\n590nm 辅灯','#f39c12'),
 (0.5,1.9,3.2,1.7,'电源管理','宽压输入 12-24V\n过压/过流/防雷','#8a5a2b'),
 (4.5,1.9,3.0,1.7,'通信上传','双模通信\n远程策略配置','#16a085'),
 (8.5,1.9,4.0,1.7,'管理端','设备健康档案\n故障预警 / 数据闭环','#7f8c8d'),
]
for x,y,w,h,t,d,c in blocks:
    ax.add_patch(FancyBboxPatch((x,y),w,h,boxstyle='round,pad=0.08',
                facecolor=c,edgecolor='#1a252f',linewidth=1.2,alpha=0.92))
    ax.text(x+w/2,y+h*0.68,t,ha='center',va='center',color='white',fontsize=11,fontweight='bold')
    ax.text(x+w/2,y+h*0.30,d,ha='center',va='center',color='white',fontsize=8.5)
def arrow(x1,y1,x2,y2):
    ax.annotate('',xy=(x2,y2),xytext=(x1,y1),arrowprops=dict(arrowstyle='->',lw=1.8,color='#2c3e50'))
for a,b in [((3.1,6.15),(4.0,6.15)),((6.6,6.15),(7.5,6.15)),((10.1,6.15),(11.0,6.15)),
            ((3.7,2.75),(4.5,2.75)),((7.5,2.75),(8.5,2.75)),((5.3,5.4),(5.3,3.6)),
            ((8.8,5.4),(8.8,3.6))]:
    arrow(*a,*b)
ax.text(7,7.7,'区域控制单元 硬件架构与数据闭环',ha='center',fontsize=15,fontweight='bold')
plt.tight_layout(); fig.savefig(os.path.join(FIG,'pcb_3_系统框图和数据流.png'),dpi=170,facecolor='w'); plt.close(fig)
print('[完成] PCB 渲染 3 张 ->',FIG)
