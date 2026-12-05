param(
    [string]$OutputDirectory = (Join-Path $PSScriptRoot 'alpha8-preview-assets'),
    [string]$PreviewPath = (Join-Path $PSScriptRoot '..\..\..\References\Tchatchimie_Alpha8_Preview.png')
)

$ErrorActionPreference = 'Stop'
Add-Type -AssemblyName System.Drawing

$source = @'
using System;
using System.Drawing;
using System.Drawing.Drawing2D;
using System.Drawing.Imaging;
using System.IO;

public static class Alpha8Art {
    static Bitmap Canvas(int w, int h) {
        var b = new Bitmap(w, h, PixelFormat.Format32bppArgb);
        using (var g = Graphics.FromImage(b)) { g.Clear(Color.Transparent); g.SmoothingMode = SmoothingMode.AntiAlias; g.PixelOffsetMode = PixelOffsetMode.HighQuality; }
        return b;
    }
    static Graphics G(Bitmap b) { var g = Graphics.FromImage(b); g.SmoothingMode = SmoothingMode.AntiAlias; g.PixelOffsetMode = PixelOffsetMode.HighQuality; return g; }
    static Color C(int a, int r, int gg, int bb) { return Color.FromArgb(a,r,gg,bb); }
    static void EllipseGradient(Graphics g, RectangleF r, Color center, Color edge) {
        using (var p = new GraphicsPath()) { p.AddEllipse(r); using (var b = new PathGradientBrush(p)) { b.CenterColor=center; b.SurroundColors=new[]{edge}; g.FillPath(b,p); } }
    }
    static void Line(Graphics g, Color c, float width, PointF a, PointF b) { using (var p = new Pen(c,width)) { p.StartCap=LineCap.Round; p.EndCap=LineCap.Round; g.DrawLine(p,a,b); } }
    static void Tga(Bitmap b, string path) {
        using (var f = new FileStream(path,FileMode.Create,FileAccess.Write)) using (var w = new BinaryWriter(f)) {
            byte[] h=new byte[18]; h[2]=2; h[12]=(byte)(b.Width&255); h[13]=(byte)(b.Width>>8); h[14]=(byte)(b.Height&255); h[15]=(byte)(b.Height>>8); h[16]=32; h[17]=40; w.Write(h);
            for(int y=0;y<b.Height;y++) for(int x=0;x<b.Width;x++) { Color p=b.GetPixel(x,y); w.Write(p.B); w.Write(p.G); w.Write(p.R); w.Write(p.A); }
        }
    }
    static Bitmap Disc() {
        int n=256; var b=Canvas(n,n); using(var g=G(b)) {
            using(var sh=new SolidBrush(C(170,5,4,8))) g.FillEllipse(sh,6,9,244,244);
            using(var br=new LinearGradientBrush(new Rectangle(4,4,248,248),C(255,255,231,157),C(255,65,35,10),LinearGradientMode.ForwardDiagonal)) g.FillEllipse(br,4,4,248,248);
            using(var p=new Pen(C(210,255,222,128),2)) g.DrawEllipse(p,8,8,240,240);
            using(var p=new Pen(C(255,36,23,9),9)) g.DrawEllipse(p,13,13,230,230);
            using(var p=new Pen(C(255,255,230,167),5)) g.DrawEllipse(p,16,16,224,224);
            using(var p=new Pen(C(220,97,55,18),4)) g.DrawEllipse(p,23,23,210,210);
            using(var p=new Pen(C(170,255,246,220),1.5f)) g.DrawEllipse(p,28,28,200,200);
            // Engraved arc marks and small studs keep the gold bezel legible at UI scale.
            for(int i=0;i<24;i++) { double a=(-140+i*12)*Math.PI/180.0; float r1=114, r2=(i%3==0)?124:119; var p1=new PointF(128+(float)Math.Cos(a)*r1,128+(float)Math.Sin(a)*r1); var p2=new PointF(128+(float)Math.Cos(a)*r2,128+(float)Math.Sin(a)*r2); Line(g,C(210,82,49,12),2,p1,p2); }
            for(int i=0;i<4;i++) { double a=(-135+i*90)*Math.PI/180.0; float x=128+(float)Math.Cos(a)*116, y=128+(float)Math.Sin(a)*116; using(var br=new SolidBrush(C(255,255,226,150))) g.FillEllipse(br,x-3,y-3,6,6); using(var p=new Pen(C(255,112,60,15),1)) g.DrawEllipse(p,x-3,y-3,6,6); }
            using(var p=new Pen(C(110,255,255,255),3)) { g.DrawArc(p,22,18,144,133,203,106); }
            g.CompositingMode=CompositingMode.SourceCopy;
            using(var br=new SolidBrush(Color.Transparent)) g.FillEllipse(br,30,30,196,196);
            g.CompositingMode=CompositingMode.SourceOver;
        } return b;
    }
    static Bitmap DiscTint() {
        int n=256; var b=Canvas(n,n); using(var g=G(b)) {
            EllipseGradient(g,new RectangleF(29,28,198,200),C(255,255,255,255),C(255,105,105,105));
            using(var br=new LinearGradientBrush(new Rectangle(40,34,170,70),C(70,255,255,255),C(0,255,255,255),LinearGradientMode.Vertical)) g.FillEllipse(br,38,34,180,105);
            using(var br=new LinearGradientBrush(new Rectangle(25,130,206,98),C(0,255,255,255),C(125,20,20,20),LinearGradientMode.Vertical)) g.FillEllipse(br,25,118,206,110);
        } return b;
    }
    static Bitmap Letter() {
        int n=256; var b=Canvas(n,n); using(var g=G(b)) {
            g.TranslateTransform(128,128); g.RotateTransform(-8); g.TranslateTransform(-128,-128);
            using(var path=new GraphicsPath()) {
                using(var font=new Font("Arial",142,FontStyle.Bold|FontStyle.Italic,GraphicsUnit.Pixel)) path.AddString("T",font.FontFamily,(int)font.Style,145,new PointF(48,27),StringFormat.GenericDefault);
                using(var shadow=(GraphicsPath)path.Clone()) { using(var m=new Matrix()) { m.Translate(4,7); shadow.Transform(m); } using(var p=new Pen(C(230,0,0,0),17)){p.LineJoin=LineJoin.Round;g.DrawPath(p,shadow);} using(var br=new SolidBrush(C(170,0,0,0)))g.FillPath(br,shadow); }
                using(var p=new Pen(C(255,8,9,14),13)){p.LineJoin=LineJoin.Round;g.DrawPath(p,path);}
                using(var br=new LinearGradientBrush(new Rectangle(54,34,150,185),C(255,255,255,255),C(255,196,200,210),LinearGradientMode.Vertical))g.FillPath(br,path);
                using(var p=new Pen(C(255,255,255,255),2)){p.LineJoin=LineJoin.Round;g.DrawPath(p,path);}
            }
        } return b;
    }
    static GraphicsPath CurveShape() {
        var p=new GraphicsPath(); p.StartFigure();
        p.AddBezier(128,0,197,0,256,57,256,128);
        p.AddBezier(256,128,256,199,197,256,128,256);
        p.AddLine(128,256,256,256); p.AddLine(256,256,256,0); p.CloseFigure(); return p;
    }
    static Bitmap CurveFill() {
        var b=Canvas(256,256); using(var g=G(b)) using(var p=CurveShape()) {
            using(var br=new LinearGradientBrush(new Rectangle(0,0,256,256),C(255,220,220,220),C(255,72,72,72),LinearGradientMode.Vertical))g.FillPath(br,p);
            using(var br=new LinearGradientBrush(new Rectangle(80,0,176,256),C(20,255,255,255),C(80,0,0,0),LinearGradientMode.Horizontal))g.FillPath(br,p);
        } return b;
    }
    static Bitmap CurveTrim() {
        var b=Canvas(256,256); using(var g=G(b)) {
            using(var p=new Pen(C(235,107,64,18),9)){p.LineJoin=LineJoin.Round;g.DrawBezier(p,128,1,197,1,255,57,255,128);g.DrawBezier(p,255,128,255,199,197,255,128,255);}
            using(var p=new Pen(C(255,255,222,150),3)){p.LineJoin=LineJoin.Round;g.DrawBezier(p,128,3,197,3,253,59,253,128);}
            using(var p=new Pen(C(230,255,248,210),1)){p.LineJoin=LineJoin.Round;g.DrawBezier(p,128,5,197,5,251,61,251,128);}
            Line(g,C(220,143,96,28),3,new PointF(255,128),new PointF(255,254));
            Line(g,C(180,255,220,140),2,new PointF(129,254),new PointF(253,254));
        } return b;
    }
    static Bitmap CurveAccent() {
        var b=Canvas(512,256); using(var g=G(b)) {
            using(var p=new GraphicsPath()) {
                p.AddBezier(165,248,214,238,216,160,254,128);
                p.AddBezier(254,128,282,150,279,226,320,246);
                p.AddLine(320,246,512,246);
                using(var pen=new Pen(C(38,255,255,255),29)){pen.LineJoin=LineJoin.Round;pen.StartCap=LineCap.Round;pen.EndCap=LineCap.Round;g.DrawPath(pen,p);}
                using(var pen=new Pen(C(115,255,255,255),14)){pen.LineJoin=LineJoin.Round;pen.StartCap=LineCap.Round;pen.EndCap=LineCap.Round;g.DrawPath(pen,p);}
                using(var pen=new Pen(C(238,255,255,255),5)){pen.LineJoin=LineJoin.Round;pen.StartCap=LineCap.Round;pen.EndCap=LineCap.Round;g.DrawPath(pen,p);}
            }
        } return b;
    }
    static Bitmap Strip() {
        var b=Canvas(1,256); using(var g=G(b)) {
            using(var br=new LinearGradientBrush(new Rectangle(0,0,1,256),C(255,180,180,180),C(255,68,68,68),LinearGradientMode.Vertical))g.FillRectangle(br,0,0,1,256);
            using(var p=new Pen(C(255,255,247,218),2))g.DrawLine(p,0,2,0,2);
            using(var p=new Pen(C(205,114,70,20),3))g.DrawLine(p,0,253,0,253);
        } return b;
    }
    static Bitmap GlowLine() {
        var b=Canvas(1,256);
        for(int y=0;y<256;y++) { double d=(y-246)/8.5; int a=(int)Math.Round(210*Math.Exp(-d*d/2)); b.SetPixel(0,y,C(a,255,255,255)); }
        return b;
    }
    public static void Build(string outDir, string previewPath) {
        Directory.CreateDirectory(outDir); Directory.CreateDirectory(Path.GetDirectoryName(previewPath));
        object[][] assets=new object[][] { new object[]{"MedallionDisc.tga",Disc()},new object[]{"MedallionTint.tga",DiscTint()},new object[]{"MedallionLetter.tga",Letter()},new object[]{"ActiveCurveFill.tga",CurveFill()},new object[]{"ActiveCurveTrim.tga",CurveTrim()},new object[]{"ActiveCurveAccent.tga",CurveAccent()},new object[]{"ActiveTabStrip.tga",Strip()},new object[]{"ActiveTabGlowLine.tga",GlowLine()} };
        foreach(var a in assets){string tgaPath=Path.Combine(outDir,(string)a[0]);Tga((Bitmap)a[1],tgaPath);((Bitmap)a[1]).Save(Path.ChangeExtension(tgaPath,".png"),ImageFormat.Png);((Bitmap)a[1]).Dispose();}
        object[][] colors=new object[][] { new object[]{"Général & Commerce",255,192,193},new object[]{"Groupe & Équipe",170,170,255},new object[]{"Azeroth & Moi",255,128,64},new object[]{"Guilde & Contacts",64,255,64},new object[]{"Journal",180,180,180} };
        using(var sheet=new Bitmap(920,550,PixelFormat.Format32bppArgb)) using(var g=G(sheet)) {
            g.Clear(Color.FromArgb(255,12,14,18));
            var gold=Image.FromFile(Path.Combine(outDir,"MedallionDisc.png")); var tint=Image.FromFile(Path.Combine(outDir,"MedallionTint.png")); var letter=Image.FromFile(Path.Combine(outDir,"MedallionLetter.png")); var fill=Image.FromFile(Path.Combine(outDir,"ActiveCurveFill.png")); var trim=Image.FromFile(Path.Combine(outDir,"ActiveCurveTrim.png")); var accent=Image.FromFile(Path.Combine(outDir,"ActiveCurveAccent.png")); var strip=Image.FromFile(Path.Combine(outDir,"ActiveTabStrip.png")); var glow=Image.FromFile(Path.Combine(outDir,"ActiveTabGlowLine.png"));
            for(int i=0;i<5;i++) {
                int y=24+i*104; string title=(string)colors[i][0]; var c=Color.FromArgb((int)colors[i][1],(int)colors[i][2],(int)colors[i][3]);
                using(var f=new Font("Arial",15,FontStyle.Bold))using(var br=new SolidBrush(Color.White))g.DrawString(title,f,br,22,y);
                int x=22, size=78, rowY=y+22;
                DrawTint(g,fill,new Rectangle(x,rowY,size,size),c,0.34f); DrawTint(g,strip,new Rectangle(x+size,rowY,850-size,size),c,0.32f);
                g.DrawImage(trim,new Rectangle(x,rowY,size,size)); DrawTint(g,tint,new Rectangle(x,rowY,size,size),c,1); g.DrawImage(gold,new Rectangle(x,rowY,size,size)); g.DrawImage(letter,new Rectangle(x,rowY,size,size));
                DrawTint(g,accent,new Rectangle(x,rowY,size*2,size),c,1); DrawTint(g,glow,new Rectangle(x+size*2,rowY,840-size*2,size),c,1);
            }
            gold.Dispose();tint.Dispose();letter.Dispose();fill.Dispose();trim.Dispose();accent.Dispose();strip.Dispose();glow.Dispose(); sheet.Save(previewPath,ImageFormat.Png);
        }
    }
    static void DrawTint(Graphics g, Image im, Rectangle r, Color c, float scale) {
        using(var attrs=new ImageAttributes()) { var m=new ColorMatrix(new float[][]{new float[]{c.R/255f*scale,0,0,0,0},new float[]{0,c.G/255f*scale,0,0,0},new float[]{0,0,c.B/255f*scale,0,0},new float[]{0,0,0,1,0},new float[]{0,0,0,0,1}}); attrs.SetColorMatrix(m); g.DrawImage(im,r,0,0,im.Width,im.Height,GraphicsUnit.Pixel,attrs); }
    }
}
'@

$drawingDirectory = Split-Path ([System.Drawing.Bitmap].Assembly.Location)
$references = @(
    [System.Drawing.Bitmap].Assembly.Location,
    [System.Drawing.Color].Assembly.Location,
    (Join-Path $drawingDirectory 'System.Private.Windows.GdiPlus.dll'),
    (Join-Path $drawingDirectory 'System.Private.Windows.Core.dll')
)
Add-Type -TypeDefinition $source -ReferencedAssemblies $references
$OutputDirectory = [IO.Path]::GetFullPath($OutputDirectory)
$PreviewPath = [IO.Path]::GetFullPath($PreviewPath)
New-Item -ItemType Directory -Path $OutputDirectory -Force | Out-Null
[Alpha8Art]::Build($OutputDirectory, $PreviewPath)
