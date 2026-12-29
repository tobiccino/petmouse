global using static System.Math;
global using static PetMouse.Catalog;
global using System.Drawing.Drawing2D;
global using System.Drawing.Imaging;
global using System.Runtime.InteropServices;
namespace PetMouse;

// Stable Swift raw values are part of the .petmouse file format.
enum Pet { sheep, tiger, cat, fold, bobtail, british, munchkin, ragdoll, bengal, sphynx, persian, jack, collie, spitz, possum, otter, capybara, penguin, panda, wolf, lion, axolotl, frog, duck, hermit, burger, spider, corgi, shiba, redPanda, fox, hamster, bunny }
enum Family { cats, dogs, wild, small, farm, spiders }
enum Move { idle, walk, run, sit, load, lie, sleep, wake, left, right, both, dizzy, dance, drag, call, roll }
record Profile(string name, Family family, int coat, int shade, int accent, string call);
record PetStyle(int? fur = null, int? eye = null, int border = 0xffffff, bool outlined = true, bool shaded = true)
{
    public int eyeColor(Pet p) => eye ?? p switch
    {
        Pet.corgi => 0x2d1c10,
        Pet.shiba => 0x261810,
        Pet.redPanda => 0xfdf8f2,
        Pet.fox => 0x261710,
        Pet.hamster => 0x261a14,
        Pet.bunny => 0x352229,
        Pet.cat => 0xffce21,
        Pet.ragdoll => 0x64c6ff,
        Pet.panda or Pet.otter or Pet.possum or Pet.capybara => 0xffefdb,
        Pet.bengal or Pet.fold or Pet.munchkin or Pet.sphynx => 0xc0e56e,
        Pet.sheep => 0xffc24a,
        _ => p.slender ? 0xffb337 : 0xfff4d9
    };
    public bool Valid() => (fur ?? 0) is >= 0 and <= 0xffffff && (eye ?? 0) is >= 0 and <= 0xffffff && border is >= 0 and <= 0xffffff;
}
static class Catalog
{
    static readonly Profile[] profiles = [
   new("Cừu",Family.farm,0xfffcf0, 0xe1d8c9, 0xb49b80, "Bee!"),
new("Hổ",Family.wild,0xffa33e, 0xd96929, 0x973e1b, "Grr!"),
new("Mèo mun",Family.cats,0x000000, 0x000000, 0xffcc27, "Meo!"),
new("Scottish Fold",Family.cats,0xc0ccda, 0x8e9db0, 0x506278, "Meo!"),
new("Japanese Bobtail",Family.cats,0xfffbf1, 0xd8c0aa, 0xee8836, "Meo!"),
new("British Shorthair",Family.cats,0x8396b7, 0x526386, 0xffb336, "Meo!"),
new("Munchkin",Family.cats,0x2e2935, 0x19151e, 0xfff7ee, "Meo!"),
new("Ragdoll",Family.cats,0xffefd6, 0xcfab8e, 0x76503e, "Meo!"),
new("Bengal",Family.cats,0xe9a352, 0xac6426, 0x5e351f, "Meo!"),
new("Sphynx",Family.cats,0xf2baa9, 0xcd8374, 0xab685e, "Meo!"),
new("Persian",Family.cats,0xfffdf9, 0xdfcfbf, 0x928179, "Meo!"),
new("Jack Russell",Family.dogs,0xfff6e6, 0xddba96, 0xb95b31, "Gâu!"),
new("Border Collie",Family.dogs,0x353649, 0x23212e, 0xfff8e5, "Gâu!"),
new("Spitz",Family.dogs,0xfff7e6, 0xe6cfb2, 0xfff7e1, "Gâu!"),
new("Possum",Family.wild,0x938692, 0x675d69, 0xf5a3a8, "Chít!"),
new("Rái cá",Family.wild,0xaa6d4a, 0x714630, 0xfbd9a6, "Chíp!"),
new("Capybara",Family.wild,0xc9925d, 0x9c623b, 0x71452f, "Khừ!"),
new("Cánh cụt",Family.wild,0x323954, 0x202339, 0xffac35, "Éc!"),
new("Gấu trúc",Family.wild,0xfffdf4, 0xd8d5d2, 0x292734, "Ưm!"),
new("Sói",Family.wild,0x8392a4, 0x495367, 0xe7ebf2, "Auu!"),
new("Sư tử",Family.wild,0xffbd50, 0xd97a21, 0xb64b20, "Gào!"),
new("Axolotl",Family.small,0xffb9c7, 0xe7779a, 0xe34676, "Bụp!"),
new("Ếch",Family.small,0x91cf61, 0x539946, 0xe9f5ab, "Ộp!"),
new("Vịt",Family.small,0xffde54, 0xecaa27, 0xff842c, "Cạp!"),
new("Cua ẩn sĩ",Family.small,0xff7655, 0xdb4232, 0xeaa14f, "Tách!"),
new("Bánh kẹp",Family.small,0xffbd58, 0xc56c31, 0x74a836, "Măm!"),
new("Nhện nhảy",Family.spiders,0x4c405e, 0x312a43, 0xebaa87, "Tít!"),
new("Corgi",Family.dogs,0xe59a45,0xbc7e39,0xfbf8f2,"Gâu!"),
new("Shiba Inu",Family.dogs,0xde8336,0xb66b2c,0xfdf6ea,"Gâu!"),
new("Gấu trúc đỏ",Family.wild,0xc65c33,0xa24b2a,0x47251b,"Chíp!"),
new("Cáo đỏ",Family.wild,0xe8762c,0xbe6124,0xfbf7f0,"Gâu!"),
new("Hamster",Family.small,0xe7a960,0xbd8b4f,0xfdf5e6,"Chít!"),
new("Thỏ bông",Family.small,0xf6f3ee,0xcac7c3,0xf7b2c4,"Chíp!"),
 ];
    public static readonly Pet[] AllPets = Enum.GetValues<Pet>().OrderBy(p => p.family).ThenBy(p => p == Pet.tiger ? 21 : (int)p).ToArray();
    public static readonly string[] Families = ["Mèo", "Chó", "Hoang dã", "Bạn nhỏ", "Nông trại", "Nhện"];
    public static readonly Move[] Gestures = [Move.walk, Move.left, Move.right, Move.both, Move.drag, Move.load, Move.roll, Move.call, Move.dance, Move.dizzy, Move.sleep];
    public static readonly string[] Actions = ["Di chuyển", "Nhấp trái", "Nhấp phải", "Nút giữa", "Kéo vật", "Tải · L", "Cuộn", "Âm lượng", "Lắc nhẹ", "Lắc mạnh", "Nghỉ"];
    public static readonly string[] Names = ["Đứng yên", "Đi bộ", "Chạy", "Ngồi", "Đang tải", "Nằm xuống", "Ngủ", "Thức dậy", "Vồ trái", "Vồ phải", "Hai chân", "Lắc mạnh", "Lắc nhẹ", "Kéo vật", "Tiếng kêu", "Lăn tròn"];
    public static readonly double[] Durations = [2.4, .46, .24, 2.4, .85, .56, 2.4, .32, .37, .37, .45, 2.4, 1.4, .68, 1.1, .44];
    extension(Pet p)
    {
        public Profile profile => profiles[(int)p];
        public Family family => p.profile.family;
        public bool meow => p is Pet.corgi or Pet.shiba or Pet.fox or Pet.redPanda or Pet.hamster or Pet.bunny;
        public bool bird => p is Pet.duck or Pet.penguin;
        public bool slender => p.family is Family.cats or Family.dogs || (p.family == Family.wild && !p.bird);
        public bool round => p.family == Family.wild && p != Pet.wolf;
        public bool shortTail => p is Pet.bobtail or Pet.capybara or Pet.panda or Pet.spitz;
        public Move galleryPose => p == Pet.cat || !p.slender ? Move.idle : Move.sit;
    }
    extension(Move m)
    {
        public bool isStrike => m is Move.left or Move.right or Move.both;
        public bool seated => m is Move.sit or Move.load;
        public bool walking => m is Move.walk or Move.run;
        public Move gesture => m switch { Move.idle or Move.run or Move.wake => Move.walk, Move.sit or Move.lie => Move.sleep, _ => m };
        public double duration => Durations[(int)m];
        public double pose => m switch { Move.walk or Move.dance => .17, Move.run or Move.left or Move.right or Move.both or Move.sit => .25, Move.roll => .78, Move.dizzy => .72, _ => .5 };
    }
    public static Color RGB(int n, double a = 1) => Color.FromArgb((int)Round(a * 255), (n >> 16) & 255, (n >> 8) & 255, n & 255);
}
