enum Family: String, CaseIterable {
  case cats = "Mèo"
  case dogs = "Chó"
  case wild = "Hoang dã"
  case small = "Bạn nhỏ"
  case farm = "Nông trại"
  case spiders = "Nhện"

  var pets: [Pet] { Pet.allCases.filter { $0.family == self } }
}

enum Pet: Int, CaseIterable {
  // Keep the saved identifiers of the original two companions.
  case cat = 2
  case fold, bobtail, british, munchkin, ragdoll, bengal, sphynx, persian
  case jack, collie, spitz
  case corgi = 27
  case shiba
  case possum = 14
  case otter, capybara, penguin, panda, wolf, lion
  case tiger = 1
  case redPanda = 29
  case fox
  case axolotl = 21
  case frog, duck, hermit, burger
  case hamster = 31
  case bunny
  case sheep = 0
  case spider = 26

  typealias Profile = (
    name: String, family: Family, coat: Int, shade: Int, accent: Int, call: String
  )
  var profile: Profile {
    switch self {
    case .cat: return ("Mèo mun", .cats, 0x000000, 0x000000, 0xffcc27, "Meo!")
    case .fold: return ("Scottish Fold", .cats, 0xc0ccda, 0x8e9db0, 0x506278, "Meo!")
    case .bobtail: return ("Japanese Bobtail", .cats, 0xfffbf1, 0xd8c0aa, 0xee8836, "Meo!")
    case .british: return ("British Shorthair", .cats, 0x8396b7, 0x526386, 0xffb336, "Meo!")
    case .munchkin: return ("Munchkin", .cats, 0x2e2935, 0x19151e, 0xfff7ee, "Meo!")
    case .ragdoll: return ("Ragdoll", .cats, 0xffefd6, 0xcfab8e, 0x76503e, "Meo!")
    case .bengal: return ("Bengal", .cats, 0xe9a352, 0xac6426, 0x5e351f, "Meo!")
    case .sphynx: return ("Sphynx", .cats, 0xf2baa9, 0xcd8374, 0xab685e, "Meo!")
    case .persian: return ("Persian", .cats, 0xfffdf9, 0xdfcfbf, 0x928179, "Meo!")
    case .jack: return ("Jack Russell", .dogs, 0xfff6e6, 0xddba96, 0xb95b31, "Gâu!")
    case .collie: return ("Border Collie", .dogs, 0x353649, 0x23212e, 0xfff8e5, "Gâu!")
    case .spitz: return ("Spitz", .dogs, 0xfff7e6, 0xe6cfb2, 0xfff7e1, "Gâu!")
    case .possum: return ("Possum", .wild, 0x938692, 0x675d69, 0xf5a3a8, "Chít!")
    case .otter: return ("Rái cá", .wild, 0xaa6d4a, 0x714630, 0xfbd9a6, "Chíp!")
    case .capybara: return ("Capybara", .wild, 0xc9925d, 0x9c623b, 0x71452f, "Khừ!")
    case .penguin: return ("Cánh cụt", .wild, 0x323954, 0x202339, 0xffac35, "Éc!")
    case .panda: return ("Gấu trúc", .wild, 0xfffdf4, 0xd8d5d2, 0x292734, "Ưm!")
    case .wolf: return ("Sói", .wild, 0x8392a4, 0x495367, 0xe7ebf2, "Auu!")
    case .lion: return ("Sư tử", .wild, 0xffbd50, 0xd97a21, 0xb64b20, "Gào!")
    case .tiger: return ("Hổ", .wild, 0xffa33e, 0xd96929, 0x973e1b, "Grr!")
    case .axolotl: return ("Axolotl", .small, 0xffb9c7, 0xe7779a, 0xe34676, "Bụp!")
    case .frog: return ("Ếch", .small, 0x91cf61, 0x539946, 0xe9f5ab, "Ộp!")
    case .duck: return ("Vịt", .small, 0xffde54, 0xecaa27, 0xff842c, "Cạp!")
    case .hermit: return ("Cua ẩn sĩ", .small, 0xff7655, 0xdb4232, 0xeaa14f, "Tách!")
    case .burger: return ("Bánh kẹp", .small, 0xffbd58, 0xc56c31, 0x74a836, "Măm!")
    case .spider: return ("Nhện nhảy", .spiders, 0x4c405e, 0x312a43, 0xebaa87, "Tít!")
    case .corgi: return ("Corgi", .dogs, 0xe59a45, 0xbc7e39, 0xfbf8f2, "Gâu!")
    case .shiba: return ("Shiba Inu", .dogs, 0xde8336, 0xb66b2c, 0xfdf6ea, "Gâu!")
    case .redPanda: return ("Gấu trúc đỏ", .wild, 0xc65c33, 0xa24b2a, 0x47251b, "Chíp!")
    case .fox: return ("Cáo đỏ", .wild, 0xe8762c, 0xbe6124, 0xfbf7f0, "Gâu!")
    case .hamster: return ("Hamster", .small, 0xe7a960, 0xbd8b4f, 0xfdf5e6, "Chít!")
    case .bunny: return ("Thỏ bông", .small, 0xf6f3ee, 0xcac7c3, 0xf7b2c4, "Chíp!")
    case .sheep: return ("Cừu", .farm, 0xfffcf0, 0xe1d8c9, 0xb49b80, "Bee!")
    }
  }

  var meow: Bool { Self.meowPets.contains(self) }
  static let meowPets: [Pet] = [.corgi, .shiba, .redPanda, .fox, .hamster, .bunny]
  var name: String { profile.name }
  var galleryPose: Move { self == .cat || !slender ? .idle : .sit }
  var family: Family { profile.family }
  var bird: Bool { self == .penguin || self == .duck }
  var slender: Bool { family == .cats || family == .dogs || (family == .wild && !bird) }
  var round: Bool { family == .wild && self != .wolf }
  var shortTail: Bool { self == .bobtail || self == .capybara || self == .panda || self == .spitz }
  var fluffy: Bool { self == .persian || self == .spitz }
  var callName: String {
    switch self {
    case .tiger, .lion: return "Gầm gừ"
    case .sheep: return "Kêu be"
    default: return String(profile.call.dropLast()) + " " + profile.call.lowercased().dropLast()
    }
  }
}
