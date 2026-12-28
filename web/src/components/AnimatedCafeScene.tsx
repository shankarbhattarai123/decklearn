"use client";

export function AnimatedCafeScene() {
  return (
    <div className="relative mx-auto w-full max-w-[660px] select-none">
      <svg
        viewBox="0 0 640 420"
        fill="none"
        xmlns="http://www.w3.org/2000/svg"
        className="h-auto w-full overflow-visible"
        role="img"
        aria-label="Animated Berlin autumn café scene with swaying trees, drifting leaves, Brandenburg Gate, and live German audio waves"
      >
        {/* ═══════════════ DRIFTING CLOUDS ═══════════════ */}
        <g className="anim-cloud" opacity="0.55">
          <path
            d="M110 72 C110 62 124 58 132 64 C138 54 156 54 162 64 C170 62 178 68 176 76 L112 76 Z"
            fill="#E5DEC9"
          />
          <path
            d="M454 64 C454 56 466 52 474 58 C480 48 498 48 504 58 C512 56 518 62 516 68 L456 68 Z"
            fill="#E5DEC9"
          />
        </g>

        {/* ═══════════════ BERLIN SKYLINE & BRANDENBURG GATE ═══════════════ */}
        {/* Left pastel buildings */}
        <rect
          x="148"
          y="174"
          width="56"
          height="120"
          rx="4"
          fill="#7A63C9"
          opacity="0.72"
        />
        <rect
          x="200"
          y="196"
          width="42"
          height="98"
          rx="3"
          fill="#A592E2"
          opacity="0.65"
        />
        {/* Right warm buildings */}
        <rect
          x="412"
          y="184"
          width="48"
          height="110"
          rx="4"
          fill="#EA4E3D"
          opacity="0.72"
        />
        <rect
          x="456"
          y="168"
          width="54"
          height="126"
          rx="4"
          fill="#F7B93E"
          opacity="0.78"
        />

        {/* Brandenburg Gate silhouette */}
        <g opacity="0.92">
          <rect
            x="252"
            y="214"
            width="136"
            height="14"
            rx="2"
            fill="#D4C7B4"
            stroke="#1E1B24"
            strokeWidth="2"
          />
          <rect
            x="266"
            y="200"
            width="108"
            height="14"
            rx="2"
            fill="#C7B8A1"
            stroke="#1E1B24"
            strokeWidth="2"
          />
          {/* Quadriga crown */}
          <path
            d="M304 200 L312 184 L320 180 L328 184 L336 200 Z"
            fill="#8D7E6A"
            stroke="#1E1B24"
            strokeWidth="2"
            strokeLinejoin="round"
          />
          {/* 6 columns */}
          {[260, 282, 304, 326, 348, 370].map((x) => (
            <rect
              key={x}
              x={x}
              y="228"
              width="10"
              height="66"
              fill="#E3D8C8"
              stroke="#1E1B24"
              strokeWidth="2"
            />
          ))}
        </g>

        {/* ═══════════════ SWAYING AUTUMN TREES ═══════════════ */}
        {/* Left green + autumn tree */}
        <g className="anim-tree-sway">
          <rect
            x="104"
            y="236"
            width="12"
            height="108"
            rx="4"
            fill="#8B5E3C"
            stroke="#1E1B24"
            strokeWidth="2.4"
          />
          <ellipse
            cx="110"
            cy="210"
            rx="42"
            ry="52"
            fill="#2D6E52"
            stroke="#1E1B24"
            strokeWidth="2.6"
          />
          <circle
            cx="144"
            cy="248"
            r="28"
            fill="#EA4E3D"
            stroke="#1E1B24"
            strokeWidth="2.4"
          />
          <circle
            cx="84"
            cy="258"
            r="24"
            fill="#F7B93E"
            stroke="#1E1B24"
            strokeWidth="2.4"
          />
        </g>

        {/* Right autumn tree */}
        <g className="anim-tree-sway" style={{ animationDelay: "1.1s" }}>
          <rect
            x="524"
            y="232"
            width="12"
            height="112"
            rx="4"
            fill="#8B5E3C"
            stroke="#1E1B24"
            strokeWidth="2.4"
          />
          <ellipse
            cx="530"
            cy="208"
            rx="40"
            ry="50"
            fill="#EA4E3D"
            stroke="#1E1B24"
            strokeWidth="2.6"
          />
          <circle
            cx="496"
            cy="250"
            r="26"
            fill="#F7B93E"
            stroke="#1E1B24"
            strokeWidth="2.4"
          />
          <circle
            cx="556"
            cy="256"
            r="24"
            fill="#2D6E52"
            stroke="#1E1B24"
            strokeWidth="2.4"
          />
        </g>

        {/* ═══════════════ ANIMATED DRIFTING AUTUMN LEAVES ═══════════════ */}
        <path
          d="M158 214 C150 214 146 220 148 228 C156 228 162 222 158 214 Z"
          fill="#EA4E3D"
          className="animate-leaf-drift"
          style={{ animationDelay: "0s", animationDuration: "6.2s" }}
        />
        <path
          d="M492 198 C484 198 480 204 482 212 C490 212 496 206 492 198 Z"
          fill="#F7B93E"
          className="animate-leaf-drift"
          style={{ animationDelay: "1.8s", animationDuration: "7.2s" }}
        />
        <path
          d="M214 188 C207 188 204 194 205 200 C212 200 217 195 214 188 Z"
          fill="#F7B93E"
          className="animate-leaf-drift"
          style={{ animationDelay: "3.4s", animationDuration: "6.8s" }}
        />
        <path
          d="M446 224 C439 224 436 230 437 236 C444 236 449 231 446 224 Z"
          fill="#2D6E52"
          className="animate-leaf-drift"
          style={{ animationDelay: "4.6s", animationDuration: "6.4s" }}
        />

        {/* Ground line */}
        <line
          x1="76"
          y1="358"
          x2="564"
          y2="358"
          stroke="#1E1B24"
          strokeWidth="2.6"
          strokeLinecap="round"
        />

        {/* ═══════════════ CAFÉ CHAIRS & BISTRO TABLE ═══════════════ */}
        {/* Left café chair */}
        <path
          d="M216 286 C214 268 236 266 238 286 L242 358 M218 326 L254 326 M250 326 L254 358"
          stroke="#1E1B24"
          strokeWidth="2.8"
          strokeLinecap="round"
          strokeLinejoin="round"
          fill="none"
        />
        {/* Right café chair */}
        <path
          d="M424 286 C426 268 404 266 402 286 L398 358 M422 326 L386 326 M390 326 L386 358"
          stroke="#1E1B24"
          strokeWidth="2.8"
          strokeLinecap="round"
          strokeLinejoin="round"
          fill="none"
        />

        {/* Bistro table stand */}
        <line
          x1="320"
          y1="312"
          x2="320"
          y2="358"
          stroke="#1E1B24"
          strokeWidth="3.5"
        />
        <path
          d="M286 358 C302 346 338 346 354 358"
          stroke="#1E1B24"
          strokeWidth="3"
          strokeLinecap="round"
          fill="none"
        />
        {/* Table top */}
        <ellipse
          cx="320"
          cy="306"
          rx="68"
          ry="16"
          fill="#FAF7F0"
          stroke="#1E1B24"
          strokeWidth="2.6"
        />

        {/* Open Notebook with gently fluttering page */}
        <path
          d="M276 300 L312 294 L312 312 L276 314 Z"
          fill="#FFFFFF"
          stroke="#1E1B24"
          strokeWidth="2.2"
          strokeLinejoin="round"
        />
        <g className="anim-page-flutter">
          <path
            d="M312 294 L346 298 L344 314 L312 312 Z"
            fill="#FFFFFF"
            stroke="#1E1B24"
            strokeWidth="2.2"
            strokeLinejoin="round"
          />
          <line
            x1="318"
            y1="301"
            x2="338"
            y2="303"
            stroke="#7A63C9"
            strokeWidth="2"
            strokeLinecap="round"
          />
          <line
            x1="318"
            y1="307"
            x2="334"
            y2="308"
            stroke="#A7A29A"
            strokeWidth="1.8"
            strokeLinecap="round"
          />
        </g>

        {/* Espresso Cup + Animated Rising Steam */}
        <path
          d="M356 284 C352 276 360 270 356 262"
          stroke="#A7A29A"
          strokeWidth="2.2"
          strokeLinecap="round"
          className="anim-steam-1"
        />
        <path
          d="M366 284 C362 276 370 270 366 262"
          stroke="#A7A29A"
          strokeWidth="2"
          strokeLinecap="round"
          className="anim-steam-2"
        />
        <path
          d="M350 290 L374 290 L371 308 C369 312 355 312 353 308 Z"
          fill="#EA4E3D"
          stroke="#1E1B24"
          strokeWidth="2.4"
          strokeLinejoin="round"
        />
        <path
          d="M374 294 C381 294 381 304 373 304"
          stroke="#1E1B24"
          strokeWidth="2.2"
          fill="none"
        />

        {/* ═══════════════ ANIMATED SPEECH BUBBLES (LIVE AUDIO + NOTES) ═══════════════ */}
        {/* Left bubble: Live German Audio Waveform */}
        <g className="animate-badge-bob">
          <rect
            x="212"
            y="84"
            width="104"
            height="58"
            rx="16"
            fill="#FFFFFF"
            stroke="#1E1B24"
            strokeWidth="2.6"
          />
          <path
            d="M258 142 L266 156 L276 142"
            fill="#FFFFFF"
            stroke="#1E1B24"
            strokeWidth="2.6"
            strokeLinejoin="round"
          />
          {/* Live animated waveform bars */}
          {[
            { x: 230, h: 14, delay: "0s", color: "#7A63C9" },
            { x: 241, h: 26, delay: "0.18s", color: "#7A63C9" },
            { x: 252, h: 34, delay: "0.35s", color: "#3A86FF" },
            { x: 263, h: 22, delay: "0.1s", color: "#EA4E3D" },
            { x: 274, h: 30, delay: "0.48s", color: "#2D6E52" },
            { x: 285, h: 18, delay: "0.26s", color: "#F7B93E" },
            { x: 296, h: 12, delay: "0.4s", color: "#7A63C9" },
          ].map((bar) => (
            <rect
              key={bar.x}
              x={bar.x}
              y={113 - bar.h / 2}
              width="5"
              height={bar.h}
              rx="2.5"
              fill={bar.color}
              className="animate-eq-bar"
              style={{
                animationDelay: bar.delay,
                transformOrigin: "center",
              }}
            />
          ))}
        </g>

        {/* Right bubble: Bouncing Musical Notes */}
        <g className="animate-badge-bob" style={{ animationDelay: "1.1s" }}>
          <rect
            x="338"
            y="106"
            width="92"
            height="54"
            rx="16"
            fill="#FFFFFF"
            stroke="#1E1B24"
            strokeWidth="2.6"
          />
          <path
            d="M366 160 L358 172 L378 160"
            fill="#FFFFFF"
            stroke="#1E1B24"
            strokeWidth="2.6"
            strokeLinejoin="round"
          />
          {/* Bouncing note 1 */}
          <g className="anim-note-1">
            <path
              d="M364 142 L364 122 L380 118 L380 138"
              stroke="#7A63C9"
              strokeWidth="2.8"
              strokeLinecap="round"
              strokeLinejoin="round"
              fill="none"
            />
            <circle cx="360" cy="143" r="4.5" fill="#7A63C9" />
            <circle cx="376" cy="139" r="4.5" fill="#7A63C9" />
          </g>
          {/* Bouncing note 2 */}
          <g className="anim-note-2">
            <path
              d="M402 142 L402 120 L412 124"
              stroke="#EA4E3D"
              strokeWidth="2.8"
              strokeLinecap="round"
              strokeLinejoin="round"
              fill="none"
            />
            <circle cx="398" cy="143" r="4.5" fill="#EA4E3D" />
          </g>
        </g>
      </svg>
    </div>
  );
}
