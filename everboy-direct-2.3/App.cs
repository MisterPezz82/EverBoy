// SPDX-License-Identifier: GPL-3.0-or-later
using System;
using System.IO;
using System.Linq;
using System.Drawing;
using System.Diagnostics;
using System.Windows.Forms;
using System.Threading.Tasks;
using System.Reflection;
using System.Collections.Concurrent;

[assembly: AssemblyTitle("EverBoy Direct")]
[assembly: AssemblyVersion("2.3.0.0")]
[assembly: AssemblyDescription("Bulk Game Boy and Game Boy Color converter for Mega EverDrive Pro")]
internal sealed partial class App : Form {
    readonly ToolTip pathsTip=new ToolTip();
    readonly Label[] routes={new Label(),new Label()};
    readonly int trim;
    void ShowRoutes(){
        string parent=dest.Text.Trim().Trim('"');
        try{if(parent.Length>0)parent=Path.GetFullPath(parent);}
        catch(ArgumentException){parent="";}catch(NotSupportedException){parent="";}catch(PathTooLongException){parent="";}
        for(int i=0;i<2;i++){
            var label=routes[i];
            string folder=parent.Length==0?"":Converter.Output(parent,i);
            label.Tag=folder;
            label.AccessibleName=Converter.Family(i)+" output folder";
            label.AccessibleDescription=folder;
            pathsTip.SetToolTip(label,folder);
            label.Invalidate();
        }
    }
    readonly TextBox dest=new TextBox();
    readonly ListBox list=new ListBox();
    readonly ProgressBar bar=new ProgressBar();
    readonly Label status;
    readonly Button choose,files,stop,open,change,save;
    readonly Timer tick=new Timer{Interval=100};
    readonly ConcurrentQueue<string> messages=new ConcurrentQueue<string>();
    Converter job;
    bool busy;
    readonly Press press=new Press();
    Button ActionButton(string title,int x,int y,int w,int h,Color bg,Color fg,EventHandler action) {
        var b=new ArcadeButton{Text=title,Face=bg,ForeColor=fg,BackColor=y==430?Card:Ink,Font=Type("Segoe UI",h>=50?17:15,FontStyle.Bold)};
        b.SetBounds(x,y,w,h);b.Click+=action;Controls.Add(b);return b;
    }
    void Choose(object sender,EventArgs e) {
        using(var d=new FolderBrowserDialog{Description="Choose a ROM folder to convert, including subfolders",ShowNewFolderButton=false})
            if(d.ShowDialog(this)==DialogResult.OK)StartRun(new[]{d.SelectedPath});
    }
    void ChooseFiles(object sender,EventArgs e) {
        using(var d=new OpenFileDialog{Multiselect=true,Filter="Game Boy ROMs and archives|*.gb;*.gbc;*.zip"})
            if(d.ShowDialog(this)==DialogResult.OK)StartRun(d.FileNames);
    }
    void ChangeFolder(object sender,EventArgs e) {
        using(var d=new FolderBrowserDialog{Description="Choose the parent folder for Game Boy and Game Boy Color",SelectedPath=dest.Text})
            if(d.ShowDialog(this)==DialogResult.OK)dest.Text=d.SelectedPath;
    }
    void SaveLog(object sender,EventArgs e) {
        using(var d=new SaveFileDialog{FileName="EverBoy conversion.txt",Filter="Text report|*.txt"})
            if(d.ShowDialog(this)==DialogResult.OK)try{File.WriteAllLines(d.FileName,job.Log);}catch(Exception ex){MessageBox.Show(this,ex.Message);}
    }
    void Flush() {
        string line;
        list.BeginUpdate();
        while(messages.TryDequeue(out line))list.Items.Add(line);
        if(list.Items.Count>0)list.TopIndex=list.Items.Count-1;
        list.EndUpdate();
    }
    async void StartRun(string[] paths) {
        if(busy || paths==null || paths.Length==0)return;
        try {
            var target=dest.Text.Trim().Trim('"');
            if(String.IsNullOrWhiteSpace(target))throw new ArgumentException("Choose an output folder first.");
            dest.Text=Path.GetFullPath(target);
            job=new Converter(dest.Text,s=>messages.Enqueue(s));
            busy=true;press.Begin();choose.Enabled=files.Enabled=change.Enabled=dest.Enabled=open.Enabled=save.Enabled=false;
            stop.Visible=stop.Enabled=true;save.Visible=false;list.Visible=bar.Visible=true;list.Items.Clear();Invalidate();
            bar.Style=ProgressBarStyle.Marquee;
            status.Text="Scanning folders and converting games...";tick.Start();
            await Task.Run(()=>job.Run(paths));
            Flush();status.Text=job.Summary;save.Enabled=true;
            press.End(job.Success,
                job.Made>0?job.Made+" BUILT":job.Same+" EXISTING");
        } catch(Exception ex){if(busy)press.End(false,"");status.Text=ex.Message;}
        finally {
            tick.Stop();busy=false;stop.Visible=stop.Enabled=bar.Visible=false;save.Visible=job!=null;Invalidate();bar.Style=ProgressBarStyle.Blocks;
            bar.Value=job!=null && job.Success?100:0;
            choose.Enabled=files.Enabled=change.Enabled=dest.Enabled=true;open.Enabled=Directory.Exists(dest.Text);
        }
    }
    App(string[] args) {
        Text="EverBoy Direct 2.3   |   Mega EverDrive Pro";
        AutoScaleMode=AutoScaleMode.None;DoubleBuffered=true;
        Font=Type("Segoe UI",15,FontStyle.Regular);BackColor=Ink;ForeColor=Color.White;
        Icon=Icon.ExtractAssociatedIcon(Assembly.GetExecutingAssembly().Location);
        trim=Math.Min(68,Math.Max(0,790-Screen.FromPoint(Cursor.Position).WorkingArea.Height));
        ClientSize=new Size(920,748-trim);StartPosition=FormStartPosition.CenterScreen;
        FormBorderStyle=FormBorderStyle.FixedSingle;MaximizeBox=false;
        Controls.Add(press);
        choose=ActionButton("Convert folder",508,430,192,55,Gold,Ink,Choose);
        files=ActionButton("Choose files",711,430,166,55,Blue,Color.White,ChooseFiles);
        dest.SetBounds(174,506,584,25);dest.Font=Type("Segoe UI",15,FontStyle.Regular);
        dest.BackColor=Card;dest.ForeColor=Color.White;dest.BorderStyle=BorderStyle.None;
        dest.AccessibleName="Parent folder";dest.Text=Path.Combine(AppDomain.CurrentDomain.BaseDirectory,"EverBoy MD");
        Controls.Add(dest);
        change=ActionButton("Change",779,495,117,45,Blue,Color.White,ChangeFolder);
        bar.SetBounds(24,693,872,3);bar.Visible=false;Controls.Add(bar);
        status=new Label{Text="Ready to convert",ForeColor=Color.White,BackColor=Ink,Font=Type("Segoe UI",15,FontStyle.Bold),
            TextAlign=ContentAlignment.MiddleLeft,UseMnemonic=false,AutoEllipsis=true};
        status.SetBounds(42,697,525,26);Controls.Add(status);
        list.SetBounds(24,609,872,83);list.IntegralHeight=false;list.BorderStyle=BorderStyle.None;list.HorizontalScrollbar=false;
        list.DrawMode=DrawMode.OwnerDrawFixed;list.ItemHeight=20;
        list.DrawItem+=(s,e)=>{
            if(e.Index<0)return;
            string line=(string)list.Items[e.Index];
            var parts=line.Split(new[]{"    "},3,StringSplitOptions.None);
            e.DrawBackground();
            var f=TextFormatFlags.VerticalCenter|TextFormatFlags.NoPrefix|TextFormatFlags.SingleLine|TextFormatFlags.EndEllipsis;
            var rect=e.Bounds;rect.X+=8;rect.Width=92;
            bool problem=parts[0]=="Skipped";
            TextRenderer.DrawText(e.Graphics,parts[0],list.Font,rect,problem?Gold:parts[0]=="Created"?Mint:Cyan,f);
            rect.X+=96;rect.Width=problem?260:390;
            TextRenderer.DrawText(e.Graphics,parts.Length>1?parts[1]:line,list.Font,rect,Color.White,f|TextFormatFlags.PathEllipsis);
            rect.X+=rect.Width+10;rect.Width=e.Bounds.Right-rect.X-5;
            string info=parts.Length>2?parts[2]:"";
            if(!problem) {
                int cut=info.IndexOf(@":\",StringComparison.Ordinal);
                if(cut>0)info=info.Substring(0,cut-1).Trim();
                if(info.Length==0)info="Session only";
            }
            TextRenderer.DrawText(e.Graphics,info,list.Font,rect,Light,f);
        };
        list.ForeColor=Light;list.BackColor=Card;list.Font=Type("Segoe UI",14,FontStyle.Regular);
        list.Visible=false;list.AccessibleName="Conversion results";Controls.Add(list);
        save=ActionButton("Save report",573,700,129,43,Blue,Color.White,SaveLog);save.Enabled=save.Visible=false;
        stop=ActionButton("Stop",573,700,129,43,Hex(0xc62253),Color.White,(s,e)=>{job.Cancel=true;stop.Enabled=false;});stop.Enabled=stop.Visible=false;
        open=ActionButton("Open output folder",712,700,184,43,Blue,Color.White,(s,e)=>{
            try{if(Directory.Exists(dest.Text))Process.Start(new ProcessStartInfo(Path.GetFullPath(dest.Text)){UseShellExecute=true});}catch(Exception ex){MessageBox.Show(this,ex.Message);}
        });open.Enabled=Directory.Exists(dest.Text);
        foreach(Control c in Controls)c.Top-=trim;
        for(int i=0;i<2;i++){
            var label=routes[i];
            label.SetBounds(24+i*446,542-trim,426,32);
            label.BackColor=Card;label.ForeColor=i==0?Mint:Cyan;
            label.Font=Type("Segoe UI",14,FontStyle.Bold);
            label.Paint+=(sender,e)=>{
                var box=(Label)sender;
                Fill(e.Graphics,box.ForeColor,0,0,4,32);
                string path=(string)box.Tag;
                TextRenderer.DrawText(e.Graphics,string.IsNullOrEmpty(path)?"Choose a parent folder":path,box.Font,
                    new Rectangle(12,0,405,32),box.ForeColor,TextFormatFlags.PathEllipsis|TextFormatFlags.SingleLine|TextFormatFlags.VerticalCenter|TextFormatFlags.NoPrefix);
            };
            Controls.Add(label);
        }
        var warning=new Label{Text="Keep the two folders separate on your SD card. Each needs its own mapper.rbf.",
            BackColor=Ink,ForeColor=Gold,Font=Type("Segoe UI",15,FontStyle.Bold),TextAlign=ContentAlignment.MiddleLeft};
        warning.SetBounds(24,575-trim,872,31);Controls.Add(warning);
        ShowRoutes();dest.TextChanged+=(s,e)=>ShowRoutes();
        Animate();
        dest.TextChanged+=(s,e)=>open.Enabled=!busy && Directory.Exists(dest.Text);
        tick.Tick+=(s,e)=>{if(!messages.IsEmpty)Flush();status.Text=String.Format("Converting    {0} created    {1} existing    {2} skipped",job.Made,job.Same,job.Failed);};
        AllowDrop=true;
        DragEnter+=(s,e)=>e.Effect=!busy&&e.Data.GetDataPresent(DataFormats.FileDrop)?DragDropEffects.Copy:DragDropEffects.None;
        DragDrop+=(s,e)=>StartRun((string[])e.Data.GetData(DataFormats.FileDrop));
        FormClosing+=(s,e)=>{if(busy){e.Cancel=true;job.Cancel=true;status.Text="Stopping after this game...";}};
        Shown+=(s,e)=>{choose.Focus();dest.Select(dest.TextLength,0);dest.ScrollToCaret();if(args.Length>0)StartRun(args);};
    }
    [STAThread] static int Main(string[] args) {
        if(args.Length>=3 && args[0]=="--batch") {
            try {
                var c=new Converter(args[1],s=>{});
                c.Run(args.Skip(2).ToArray());
                Console.WriteLine(c.Summary);
                foreach(string s in c.Log.Skip(1))Console.WriteLine(s);
                return c.Success?0:1;
            }catch(Exception ex){Console.Error.WriteLine(ex.Message);return 2;}
        }
        Application.EnableVisualStyles();Application.SetCompatibleTextRenderingDefault(false);
        Application.Run(new App(args));return 0;
    }
}
