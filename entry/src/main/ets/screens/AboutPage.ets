// Screen "About": About Birday: the developer's logo, the short bio ('I'm a polite guy…'), a row of link buttons (Instagram, Telegram, Play Store, GitHub, Website, each opening its page in the browser), then rows: Version (v1.0.0 (1)), Share Birday, Privacy policy, Contact the developer, and 'Show the intro', which opens the Welcome intro. A back button in a top bar.
// Keep the root id 'page_About', the pathStack consumer and this frame (Stack > Column > AppBar, then
// the content): the factory's walker and the navigation host rely on them. A floating button and the kit's
// overlay parts (ConfirmDialog, ContentDialog, BottomSheet, NavDrawer) go last in the Stack.
// Push other screens with this.pathStack.pushPathByName(<name>, <string param>).
import { bundleManager, common } from '@kit.AbilityKit';
import { hilog } from '@kit.PerformanceAnalysisKit';
import { AppColors, Size, Space, Type } from '../theme/Theme';
import { AppBar, Icons } from '../kit/Kit';
import { vibrateTap } from '../common/Haptics';
import { AboutRow } from '../components/about/AboutRow';
import {
  DEV_EMAIL, DEV_GITHUB, DEV_INSTAGRAM, DEV_PLAY_STORE, DEV_SITE, DEV_TELEGRAM, openUri, PRIVACY_URL, shareApp
} from '../components/about/AboutActions';

@ComponentV2
export struct AboutPage {
  @Consumer('pathStack') pathStack: NavPathStack = new NavPathStack();
  @Local versionText: string = '\u2014';

  aboutToAppear(): void {
    try {
      const info = bundleManager.getBundleInfoForSelfSync(bundleManager.BundleFlag.GET_BUNDLE_INFO_DEFAULT);
      this.versionText = `v${info.versionName} (${info.versionCode})`;
    } catch (e) {
      hilog.error(0x0001, 'About', 'no bundle info: %{public}s', JSON.stringify(e));
    }
  }

  private toast(message: Resource): void {
    this.getUIContext().getPromptAction().showToast({ message: message });
  }

  private async open(uri: string): Promise<void> {
    vibrateTap();
    const context = this.getUIContext().getHostContext() as common.UIAbilityContext;
    if (!(await openUri(context, uri))) {
      this.toast($r('app.string.about_no_app_found'));
    }
  }

  private async share(): Promise<void> {
    vibrateTap();
    const context = this.getUIContext().getHostContext() as common.UIAbilityContext;
    const result = await shareApp(context);
    if (result === 'copied') {
      this.toast($r('app.string.details_copied'));
    } else if (result === 'failed') {
      this.toast($r('app.string.share_failed'));
    }
  }

  build() {
    NavDestination() {
      Stack({ alignContent: Alignment.BottomEnd }) {
        Column() {
          AppBar({ title: $r('app.string.title_About'), onBack: () => { this.pathStack.pop(); } })
          Scroll() {
            Column({ space: Space.m }) {
              Image($r('app.media.about_logo'))
                .id('about_logo')
                .width('100%')
                .height(84)
                .padding(Space.m)
                .objectFit(ImageFit.Contain)
                .fillColor(AppColors.brand)
                .accessibilityText($r('app.string.about_logo_label'))
              Text($r('app.string.about_description'))
                .id('about_description')
                .fontSize(Type.body)
                .fontColor(AppColors.textSecondary)
                .textAlign(TextAlign.Center)
                .width('100%')
                .constraintSize({ minHeight: 24 })
                .padding({ left: Space.xl, right: Space.xl })
              this.links()
              Divider().color(AppColors.divider).margin({ left: Space.l, right: Space.l })
              this.rows()
            }
            .width('100%')
            .padding({ top: Space.m, bottom: Space.xl })
          }
          .layoutWeight(1)
          .align(Alignment.Top)
          .scrollBar(BarState.Off)
        }
        .width('100%')
        .height('100%')
      }
      .width('100%')
      .height('100%')
      .backgroundColor(AppColors.background)
    }
    .hideTitleBar(true)
    .id('page_About')
  }

  @Builder
  linkItem(symbol: Resource, label: Resource, eid: string, url: string) {
    Column({ space: 2 }) {
      SymbolGlyph(symbol)
        .fontSize(Size.icon)
        .fontColor([AppColors.brand])
        .height(Size.tap)
      Text(label)
        .fontSize(Type.caption)
        .fontColor(AppColors.textSecondary)
        .maxLines(1)
    }
    .id(eid)
    .constraintSize({ minHeight: Size.button })
    .accessibilityGroup(true)
    .accessibilityText(label)
    .onClick(() => {
      this.open(url);
    })
    .layoutWeight(1)
  }

  @Builder
  links() {
    Row() {
      this.linkItem(Icons.camera, $r('app.string.about_instagram'), 'about_link_instagram', DEV_INSTAGRAM)
      this.linkItem(Icons.send, $r('app.string.about_telegram'), 'about_link_telegram', DEV_TELEGRAM)
      this.linkItem(Icons.bag, $r('app.string.about_play_store'), 'about_link_play_store', DEV_PLAY_STORE)
      this.linkItem(Icons.folder, $r('app.string.about_github'), 'about_link_github', DEV_GITHUB)
      this.linkItem(Icons.link, $r('app.string.about_site'), 'about_link_site', DEV_SITE)
    }
    .width('100%')
    .justifyContent(FlexAlign.SpaceEvenly)
    .padding({ top: Space.s, bottom: Space.s })
  }

  @Builder
  rows() {
    Column() {
      AboutRow({
        symbol: Icons.info, title: $r('app.string.about_version'), subtitle: this.versionText,
        subtitleId: 'about_version', chevron: false, eid: 'about_version_row'
      })
      AboutRow({
        symbol: $r('sys.symbol.arrowshape_turn_up_right'), title: $r('app.string.about_share_title'), subtitle: $r('app.string.about_share_summary'),
        eid: 'about_share', onTap: () => { this.share(); }
      })
      AboutRow({
        symbol: Icons.lock, title: $r('app.string.about_privacy_title'), eid: 'about_privacy',
        onTap: () => { this.open(PRIVACY_URL); }
      })
      AboutRow({
        symbol: Icons.mail, title: $r('app.string.about_contact_title'), subtitle: DEV_EMAIL, eid: 'about_contact',
        onTap: () => { this.open(`mailto:${DEV_EMAIL}?subject=Birday`); }
      })
      AboutRow({
        symbol: Icons.play, title: $r('app.string.about_intro_title'), subtitle: $r('app.string.about_intro_summary'),
        eid: 'about_intro', onTap: () => {
          vibrateTap();
          this.pathStack.pushPathByName('Welcome', '');
        }
      })
    }
    .width('100%')
  }
}
