/// 재료 단가표 (락코스트.xlsx 기준)
///
/// 앱의 "재료 일괄 불러오기"가 이 목록을 읽어 재료와 기준 단가를 등록한다.
/// 단가 = 구매가격 / 구매수량 (구매 단위 1개당이 아니라 g·개 1단위당 원가)
class CatalogItem {
  const CatalogItem(this.name, this.unit, this.quantity, this.price);

  final String name;

  /// 기준 단위: g / ml / 개
  final String unit;

  /// 구매 수량 (기준 단위)
  final double quantity;

  /// 구매 가격 (원)
  final int price;

  /// 기준 단위 1당 원가
  double get unitCost => quantity > 0 ? price / quantity : 0;
}

const List<CatalogItem> kIngredientCatalog = [
  CatalogItem('S500', 'g', 500, 4620),
  CatalogItem('SP(유화제)', 'g', 5000, 3600),
  CatalogItem('강력(코끼리)', 'g', 20000, 28000),
  CatalogItem('갱지가다미니(원)', '개', 500, 2500),
  CatalogItem('갱지가다미니띠지', '개', 500, 2200),
  CatalogItem('건조쑥분말(신광)', 'g', 2000, 44000),
  CatalogItem('건조크렌베리', 'g', 1000, 9200),
  CatalogItem('건포도', 'g', 1000, 7700),
  CatalogItem('계란특란', '개', 30, 7500),
  CatalogItem('계피(신광)', 'g', 200, 3000),
  CatalogItem('고운앙금', 'g', 5000, 19000),
  CatalogItem('곰중력', 'g', 20000, 25500),
  CatalogItem('균주', 'g', 1000, 170000),
  CatalogItem('그린파우더(녹차)', 'g', 1000, 130000),
  CatalogItem('내츄럴믹스녹차', 'g', 250, 14000),
  CatalogItem('내츄럴믹스딸기', 'g', 250, 27000),
  CatalogItem('내츄럴믹스망고', 'g', 250, 13500),
  CatalogItem('냉동고구마다이스12mm', 'g', 2500, 16500),
  CatalogItem('냉동블루베리', 'g', 1000, 7800),
  CatalogItem('냉동이스트', 'g', 3500, 38200),
  CatalogItem('다진냉동마늘', 'g', 1000, 3000),
  CatalogItem('다크아마레나체리(선인)', 'g', 1000, 15950),
  CatalogItem('대두유(롯데)', 'g', 18000, 60000),
  CatalogItem('데코화이트', 'g', 1000, 5200),
  CatalogItem('딸기리플잼', 'g', 1000, 8000),
  CatalogItem('땅콩버터(선인)', 'g', 2000, 20300),
  CatalogItem('레몬즙', 'g', 750, 3400),
  CatalogItem('롤치즈', 'g', 1000, 16500),
  CatalogItem('리치스위트콘', 'g', 425, 1200),
  CatalogItem('마늘분말', 'g', 450, 7200),
  CatalogItem('마스카포네', 'g', 1000, 18500),
  CatalogItem('마스타소스모아(소)', 'g', 680, 4800),
  CatalogItem('마요네즈(오뚜기)', 'g', 3200, 16400),
  CatalogItem('매콤피자맛소세지', '개', 14, 9900),  // 엑셀의 g 표기를 낱개(개)로 해석
  CatalogItem('미니컵', '개', 100, 4200),  // 엑셀의 g 표기를 낱개(개)로 해석
  CatalogItem('미로와(데코젤제원)', 'g', 3000, 30000),
  CatalogItem('바질페스토', 'g', 1000, 19000),
  CatalogItem('바카디골드럼', 'g', 750, 26000),
  CatalogItem('반건조무화과', 'g', 2000, 32500),
  CatalogItem('반건조무화과다이스', 'g', 10000, 132500),
  CatalogItem('베이커리치즈(서울)', '개', 100, 19000),  // 사용자 확인: 100매 벌크 19,000원 (장당 190원)
  CatalogItem('베이컨(사조)', 'g', 1000, 16500),  // 사용자 확인: 1kg 16,500원 (엑셀의 45는 1장 무게)
  CatalogItem('베이킹파우다(신광)', 'g', 300, 2400),
  CatalogItem('보늬밤통조림S', 'g', 3000, 51000),
  CatalogItem('분당(꼬미다)', 'g', 1000, 3500),
  CatalogItem('블랙올리브', 'g', 3000, 15500),
  CatalogItem('블루베리파이필링', 'g', 1000, 8500),
  CatalogItem('비닐짤주머니', '개', 100, 10000),  // 엑셀의 g 표기를 낱개(개)로 해석
  CatalogItem('빅플라워타르트쉘', '개', 80, 98000),  // 엑셀의 g 표기를 낱개(개)로 해석
  CatalogItem('사과다이스', 'g', 3000, 17500),
  CatalogItem('사과리플잼', 'g', 1000, 12500),
  CatalogItem('사틴레드벨벳케이크믹스', 'g', 10000, 99000),
  CatalogItem('생크림(에버휩)', 'g', 1030, 3150),
  CatalogItem('설탕', 'g', 15000, 20000),
  CatalogItem('소금', 'g', 15000, 16000),
  CatalogItem('수입화이트커버처(블랑에끼리브)', 'g', 2500, 53000),
  CatalogItem('슈가파우다(성림)', 'g', 3000, 8500),
  CatalogItem('식용숯분말파우더', 'g', 1000, 112800),
  CatalogItem('실버쇼트닝프리', 'g', 4500, 30000),
  CatalogItem('쌀가루강력(대두)', 'g', 3000, 20500),
  CatalogItem('쌀가루박력(대두)', 'g', 3000, 13200),
  CatalogItem('쌀튀밥', 'g', 5500, 26900),
  CatalogItem('쎄미드라이토마토', 'g', 1000, 19490),
  CatalogItem('아몬드분말', 'g', 1000, 11000),
  CatalogItem('아즈끼빙수용앙금', 'g', 5000, 17400),
  CatalogItem('아카시아청꿀', 'g', 2000, 7000),
  CatalogItem('알데이아스레드', 'g', 5000, 22000),
  CatalogItem('알파콘', 'g', 5000, 13500),
  CatalogItem('앵커FP버터', 'g', 454, 8600),
  CatalogItem('에멘탈치즈(가는슈레드)', 'g', 1000, 28600),
  CatalogItem('에프리코트혼당', 'g', 4000, 28000),
  CatalogItem('엑셀런스휘핑크림', 'g', 1000, 10600),
  CatalogItem('엑스트라드라이버터', 'g', 1000, 26500),
  CatalogItem('연유(서울튜브)', 'g', 500, 5100),
  CatalogItem('오란다콩', 'g', 4000, 30900),
  CatalogItem('오텐틱듀럼', 'g', 1000, 19500),
  CatalogItem('오트밀(퀵롤드오츠)', 'g', 500, 3000),
  CatalogItem('옥수수전분(혼합갈분)', 'g', 2000, 6500),
  CatalogItem('완두베기', 'g', 2000, 10000),
  CatalogItem('우유버터(롯데)', 'g', 4500, 59000),
  CatalogItem('이온물엿(소)', 'g', 8000, 9500),
  CatalogItem('이지멀티그레인', 'g', 15000, 112000),
  CatalogItem('인절미(빙수떡)', 'g', 1770, 14000),
  CatalogItem('전지분유', 'g', 1000, 19500),
  CatalogItem('정종', 'g', 1800, 13000),
  CatalogItem('참깨', 'g', 1000, 9500),
  CatalogItem('찹쌀가루(양반)', 'g', 5000, 24000),
  CatalogItem('춘설앙금', 'g', 5000, 18500),
  CatalogItem('카라멜페이스트', 'g', 1000, 6600),
  CatalogItem('칼리바우트다크', 'g', 2500, 84000),
  CatalogItem('칼리바우트화이트', 'g', 2500, 85000),
  CatalogItem('커피액기스', 'g', 1000, 26000),
  CatalogItem('코코넛분말', 'g', 400, 5200),
  CatalogItem('크로아상(일반버터)(제원)', '개', 31, 61000),  // 엑셀의 g 표기를 낱개(개)로 해석
  CatalogItem('크리미비트(유니온)', 'g', 10000, 114000),
  CatalogItem('크림치즈(필라델피아)', 'g', 2000, 36200),
  CatalogItem('타피오카202', 'g', 2000, 16000),
  CatalogItem('타피오카C', 'g', 2000, 38000),
  CatalogItem('타피오카T', 'g', 15000, 77000),
  CatalogItem('통밀', 'g', 10000, 15000),
  CatalogItem('통팥앙금35s(저당대)', 'g', 5000, 20000),
  CatalogItem('파인애플다이스', 'g', 1000, 20500),
  CatalogItem('파파야다이스', 'g', 1000, 19000),
  CatalogItem('판젤라틴', 'g', 1000, 45100),
  CatalogItem('팥베기', 'g', 2000, 10000),
  CatalogItem('퍼머스올리브유', 'g', 5000, 45000),
  CatalogItem('플라워타르트쉘', '개', 200, 95000),  // 엑셀의 g 표기를 낱개(개)로 해석
  CatalogItem('피스타치오', 'g', 1000, 50000),
  CatalogItem('피아몬드(슬라이스아몬드)', 'g', 1000, 17500),
  CatalogItem('피자소스(롯데)', 'g', 2000, 8800),
  CatalogItem('피자치즈100(펠렛서울)', 'g', 2500, 27000),
  CatalogItem('하이물엿', 'g', 24000, 34000),
  CatalogItem('하이슈거코트(삼양사)', 'g', 10000, 33000),
  CatalogItem('할라피뇨(델솔)', 'g', 2800, 14500),
  CatalogItem('해바라기씨', 'g', 1000, 4000),
  CatalogItem('현미튀밥', 'g', 3000, 21500),
  CatalogItem('호두분태', 'g', 1000, 14000),
  CatalogItem('호밀', 'g', 3000, 8000),
  CatalogItem('호박씨', 'g', 10000, 84000),
  CatalogItem('홀그레인머스타드', 'g', 820, 10500),
  CatalogItem('홍국쌀가루', 'g', 1000, 28500),
  CatalogItem('화인휘프', 'g', 1000, 6750),
  CatalogItem('황설탕', 'g', 3000, 6000),
  CatalogItem('흑임자', 'g', 1000, 14500),
  CatalogItem('옥수수레진', 'g', 1000, 13000),
  CatalogItem('코코아분말(스페인산선인)', 'g', 1000, 25500),
  CatalogItem('바닐라빈페이스트', 'g', 1000, 160000),
  CatalogItem('흑설탕', 'g', 1000, 2800),
  CatalogItem('롤무지(두꺼운것)0.04mm', '개', 1, 55000),  // 엑셀의 g 표기를 낱개(개)로 해석
  CatalogItem('프레즐소금(펄솔트)', 'g', 500, 3600),
  CatalogItem('코팅다크(브룬제원)', 'g', 5000, 78000),
  CatalogItem('냉동고구마', 'g', 2000, 12400),
  CatalogItem('우유', 'g', 930, 2093),
  CatalogItem('베이킹소다(BS)', 'g', 1000, 2800),
];
