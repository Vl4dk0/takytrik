import Actions
import PadModel
import Testing

@Test func aSliderWithoutALevelReportsNone() async {
    #expect(await SystemActionRunner().beginSlide(.named(.switchTabs)) == nil)
}
