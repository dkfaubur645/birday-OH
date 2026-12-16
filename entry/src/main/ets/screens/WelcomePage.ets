// Screen "Welcome": The intro of the original's WelcomeActivity: pages the user moves through with a next button, the first 'Welcome to Birday!' with its description, the last with a button that ends the intro and goes back where it was opened.
// Keep the root id 'page_Welcome', the pathStack consumer and this frame (Stack > Column > AppBar, then
// the content): the factory's walker and the navigation host rely on them. A floating button and the kit's
// overlay parts (ConfirmDialog, ContentDialog, BottomSheet, NavDrawer) go last in the Stack.
// Push other screens with this.pathStack.pushPathByName(<name>, <string param>).
// The original has no title bar on the intro: the AppBar is left out and Back leaves it. It is opened from
// About only, never at launch.
import { Space, Type } from '../theme/Theme';
import { IconButton, Icons } from '../kit/Kit';
import { WelcomeSlide } from '../components/welcome/WelcomeSlide';
import { WelcomeDots } from '../components/welcome/WelcomeDots';

@ComponentV2
export struct WelcomePage {
  @Consumer('pathStack') pathStack: NavPathStack = new NavPathStack();
  @Local current: number = 0;
  private controller: SwiperController = new SwiperController();
  private readonly titles: Resource[] = [
    $r('app.string.welcome_slide_one_title'),
    $r('app.string.welcome_slide_two_title'),
    $r('app.string.welcome_slide_three_title')
  ];
  private readonly backgrounds: Resource[] = [
    $r('app.color.welcome_slide_one'),
    $r('app.color.welcome_slide_two'),
    $r('app.color.welcome_slide_three')
  ];

  private isLast(): boolean {
    return this.current >= this.titles.length - 1;
  }

  private next(): void {
    if (this.isLast()) {
      this.pathStack.pop();
      return;
    }
    this.controller.changeIndex(this.current + 1, true);
  }

  build() {
    NavDestination() {
      Stack({ alignContent: Alignment.BottomEnd }) {
        Column() {
          Text(this.titles[this.current])
            .id('welcome_title')
            .width('100%')
            .constraintSize({ minHeight: 24 })
            .fontSize(Type.display)
            .fontWeight(FontWeight.Bold)
            .fontColor($r('app.color.welcome_on_slide'))
            .textAlign(TextAlign.Center)
            .padding({ left: Space.xl, right: Space.xl, top: Space.xxl, bottom: Space.l })

          Swiper(this.controller) {
            WelcomeSlide({
              picture: $r('app.media.welcome_slide_one'),
              description: $r('app.string.welcome_slide_one_description'),
              slideId: 'welcome_description_1'
            })
            WelcomeSlide({
              picture: $r('app.media.welcome_slide_two'),
              description: $r('app.string.welcome_slide_two_description'),
              slideId: 'welcome_description_2'
            })
            WelcomeSlide({
              picture: $r('app.media.welcome_slide_three'),
              description: $r('app.string.welcome_slide_three_description'),
              slideId: 'welcome_description_3'
            })
          }
          .index(this.current)
          .loop(false)
          .indicator(false)
          .autoPlay(false)
          .width('100%')
          .layoutWeight(1)
          .onChange((index: number) => {
            this.current = index;
          })

          Stack({ alignContent: Alignment.End }) {
            Row() {
              WelcomeDots({ count: this.titles.length, current: this.current })
            }
            .width('100%')
            .justifyContent(FlexAlign.Center)

            IconButton({
              symbol: this.isLast() ? Icons.check : Icons.chevronRight,
              label: this.isLast() ? $r('app.string.welcome_done_label') : $r('app.string.welcome_next_label'),
              eid: 'welcome_next',
              tint: $r('app.color.welcome_on_slide'),
              onTap: () => { this.next(); }
            })
          }
          .width('100%')
          .height(56)
          .padding({ left: Space.l, right: Space.l })
        }
        .width('100%')
        .height('100%')
      }
      .width('100%')
      .height('100%')
      .backgroundColor(this.backgrounds[this.current])
      .animation({ duration: 300 })
      .expandSafeArea([SafeAreaType.SYSTEM], [SafeAreaEdge.BOTTOM])
    }
    .hideTitleBar(true)
    .id('page_Welcome')
  }
}
