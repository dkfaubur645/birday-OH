import { Space } from '../../theme/Theme';

/** The page indicator: one dot per page, the current one filled in the text colour. */
@ComponentV2
export struct WelcomeDots {
  @Param @Require count: number;
  @Param @Require current: number;

  build() {
    Row({ space: Space.s }) {
      ForEach(Array.from({ length: this.count }, (_: number, i: number) => i), (i: number) => {
        Circle({ width: 12, height: 12 })
          .fill(i === this.current ? $r('app.color.welcome_on_slide') : $r('app.color.welcome_dot_off'))
      }, (i: number) => `${i}_${this.current}`)
    }
    .accessibilityText($r('app.string.welcome_page_indicator', this.current + 1, this.count))
  }
}
