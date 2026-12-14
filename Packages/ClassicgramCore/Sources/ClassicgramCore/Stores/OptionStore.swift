import Observation
import TDLibSwift

@MainActor
@Observable
public final class OptionStore {
    private var values: [String: OptionValue] = [:]

    public init() {}

    public func value(named name: String) -> OptionValue? {
        values[name]
    }

    func apply(_ update: UpdateOption) {
        if case .optionValueEmpty = update.value {
            values[update.name] = nil
        } else {
            values[update.name] = update.value
        }
    }
}
