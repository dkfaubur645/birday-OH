import { Space, Type } from '../../theme/Theme';

/** One slide of the intro below its title: the picture in the middle, the description under it. */
@ComponentV2
export struct WelcomeSlide {
  @Param @Require picture: Resource;
  @Param @Require description: ResourceStr;
  @Param slideId: string = '';

  build() {
    Column() {
      Column() {
        Image(this.picture)
          .width('80%')
          .aspectRatio(1)
          .objectFit(ImageFit.Contain)
      }
      .layoutWeight(1)
      .width('100%')
      .justifyContent(FlexAlign.Center)

      Text(this.description)
        .id(this.slideId)
        .width('100%')
        .constraintSize({ minHeight: 24 })
        .fontSize(Type.body)
        .fontColor($r('app.color.welcome_on_slide'))
        .textAlign(TextAlign.Center)
        .padding({ left: Space.xl, right: Space.xl, bottom: Space.xl })
    }
    .width('100%')
    .height('100%')
  }
}
