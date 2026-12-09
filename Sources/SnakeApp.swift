
import SwiftUI

struct Point: Hashable { var x: Int; var y: Int }

final class SnakeModel: ObservableObject {
    let n = 20
    @Published var snake: [Point] = []
    @Published var food = Point(x: 5, y: 5)
    @Published var score = 0
    @Published var best = UserDefaults.standard.integer(forKey: "snake-best")
    @Published var running = false
    @Published var gameOver = false

    private var dir = Point(x: 1, y: 0)
    private var pending: [Point] = []
    private var timer: Timer?
    private var interval = 0.15

    func start() {
        snake = [Point(x: 10, y: 10), Point(x: 9, y: 10), Point(x: 8, y: 10)]
        dir = Point(x: 1, y: 0); pending = []; score = 0; interval = 0.15
        gameOver = false; running = true
        placeFood(); schedule()
    }

    func turn(_ d: Point) {
        let last = pending.last ?? dir
        if d.x + last.x == 0 && d.y + last.y == 0 { return }
        if pending.count < 3 { pending.append(d) }
    }

    private func schedule() {
        timer?.invalidate()
        timer = Timer.scheduledTimer(withTimeInterval: interval, repeats: false) { [weak self] _ in self?.step() }
    }

    private func placeFood() {
        let free = (0..<n).flatMap { x in (0..<n).map { Point(x: x, y: $0) } }.filter { !snake.contains($0) }
        food = free.randomElement() ?? food
    }

    private func step() {
        guard running else { return }
        if !pending.isEmpty { dir = pending.removeFirst() }
        let head = Point(x: snake[0].x + dir.x, y: snake[0].y + dir.y)
        let eats = head == food
        let body = eats ? snake : Array(snake.dropLast())
        if head.x < 0 || head.y < 0 || head.x >= n || head.y >= n || body.contains(head) {
            running = false; gameOver = true
            if score > best { best = score; UserDefaults.standard.set(best, forKey: "snake-best") }
            return
        }
        snake.insert(head, at: 0)
        if eats { score += 1; interval = max(0.07, 0.15 - Double(score) * 0.004); placeFood() }
        else { snake.removeLast() }
        schedule()
    }
}

struct ContentView: View {
    @StateObject private var m = SnakeModel()

    var body: some View {
        VStack(spacing: 16) {
            HStack {
                Text("Змійка").font(.largeTitle.bold())
                Spacer()
                VStack(alignment: .trailing) {
                    Text("Рахунок \(m.score)")
                    Text("Рекорд \(m.best)").foregroundStyle(.secondary)
                }.monospacedDigit()
            }
            GeometryReader { geo in
                let cell = geo.size.width / CGFloat(m.n)
                ZStack(alignment: .topLeading) {
                    RoundedRectangle(cornerRadius: 10).fill(Color(.secondarySystemBackground))
                    Circle().fill(.red).frame(width: cell * 0.72, height: cell * 0.72)
                        .offset(x: CGFloat(m.food.x) * cell + cell * 0.14, y: CGFloat(m.food.y) * cell + cell * 0.14)
                    ForEach(Array(m.snake.enumerated()), id: \.offset) { i, p in
                        RoundedRectangle(cornerRadius: 5)
                            .fill(i == 0 ? Color.green : Color.green.opacity(0.75))
                            .frame(width: cell - 3, height: cell - 3)
                            .offset(x: CGFloat(p.x) * cell + 1.5, y: CGFloat(p.y) * cell + 1.5)
                    }
                    if !m.running {
                        VStack(spacing: 10) {
                            Text(m.gameOver ? "Гру закінчено" : "Готові?").font(.title2.bold())
                            Button(m.gameOver ? "Ще раз" : "Грати") { m.start() }
                                .buttonStyle(.borderedProminent)
                        }
                        .frame(maxWidth: .infinity, maxHeight: .infinity)
                        .background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: 10))
                    }
                }
                .gesture(DragGesture(minimumDistance: 20).onEnded { v in
                    let dx = v.translation.width, dy = v.translation.height
                    if abs(dx) > abs(dy) { m.turn(Point(x: dx > 0 ? 1 : -1, y: 0)) }
                    else { m.turn(Point(x: 0, y: dy > 0 ? 1 : -1)) }
                })
            }
            .aspectRatio(1, contentMode: .fit)
            Text("Свайпайте по полю, щоб повертати").font(.footnote).foregroundStyle(.secondary)
            Spacer()
        }
        .padding()
    }
}

@main
struct SnakeApp: App {
    var body: some Scene { WindowGroup { ContentView() } }
}
