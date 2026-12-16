// The top of the Experimental screen, kept compact: the disclaimer with its warning icon, the app version and the
// two buttons (Check GitHub, Translate the app), which the screen opens in the browser.
import { AppColors, Size, Space, Type } from '../../theme/Theme';
import { Icons, SecondaryButton } from '../../kit/Kit';

@ComponentV2
export struct ExperimentalHeader {
  @Param version: string = '';
  @Event onGithub: () => void = () => {
  };
  @Event onTranslate: () => void = () => {
  };

  build() {
    Column({ space: Space.s }) {
      Row({ space: Space.m }) {
        SymbolGlyph(Icons.warning)
          .fontSize(Size.icon * 1.5)
          .fontColor([AppColors.danger])
        Text($r('app.string.experimental_disclaimer'))
          .id('exp_disclaimer')
          .fontSize(Type.caption)
          .fontColor(AppColors.brand)
          .constraintSize({ minHeight: 24 })
      }
      .width('100%')

      Text(this.version)
        .id('exp_version')
        .fontSize(Type.caption)
        .fontColor(AppColors.textSecondary)
        .textAlign(TextAlign.Center)
        .width('100%')
        .constraintSize({ minHeight: 20 })

      Column({ space: Space.s }) {
        SecondaryButton({
          label: $r('app.string.check_github'),
          eid: 'exp_github',
          fill: true,
          onTap: () => {
            this.onGithub();
          }
        })
        SecondaryButton({
          label: $r('app.string.translate_app'),
          eid: 'exp_translate',
          fill: true,
          onTap: () => {
            this.onTranslate();
          }
        })
      }
      .width('100%')
    }
    .width('100%')
    .padding({ left: Space.l, right: Space.l, top: Space.m, bottom: Space.s })
  }
}
