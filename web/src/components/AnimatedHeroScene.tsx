"use client";

interface AnimatedHeroSceneProps {
  onTapAudio?: () => void;
}

export function AnimatedHeroScene({ onTapAudio }: AnimatedHeroSceneProps) {
  return (
    <div className="relative mx-auto w-full max-w-[660px] select-none">
      <svg
        viewBox="0 0 640 460"
        fill="none"
        xmlns="http://www.w3.org/2000/svg"
        className="h-auto w-full overflow-visible"
        role="img"
        aria-label="Animated student wearing purple headphones typing on a laptop with floating German flashcards"
      >
        {/* Subtle warm floor shadow */}
        <ellipse
          cx="320"
          cy="428"
          rx="250"
          ry="18"
          fill="currentColor"
          className="text-[var(--ink)] opacity-[0.06]"
        />

        {/* ═══════════════ FLOATING FLASHCARDS (INDEPENDENT MOTION) ═══════════════ */}
        {/* Card 1: Cream card with pulsing audio wave */}
        <g
          className="anim-card-1 cursor-pointer"
          onClick={onTapAudio}
        >
          <rect
            x="295"
            y="62"
            width="64"
            height="82"
            rx="11"
            fill="#FAF7F0"
            stroke="#1E1B24"
            strokeWidth="2.6"
          />
          {/* Animated sound arcs inside card 1 */}
          <circle cx="316" cy="103" r="3.5" fill="#7A63C9" />
          <path
            d="M324 95 C329 99 329 107 324 111"
            stroke="#7A63C9"
            strokeWidth="2.6"
            strokeLinecap="round"
            className="anim-wave-ring"
          />
          <path
            d="M332 89 C340 96 340 110 332 117"
            stroke="#7A63C9"
            strokeWidth="2.6"
            strokeLinecap="round"
            className="anim-wave-ring"
            style={{ animationDelay: "0.35s" }}
          />
          <path
            d="M340 84 C350 94 350 112 340 122"
            stroke="#7A63C9"
            strokeWidth="2.4"
            strokeLinecap="round"
            className="anim-wave-ring"
            style={{ animationDelay: "0.7s" }}
          />
          <text
            x="327"
            y="80"
            textAnchor="middle"
            fill="#3A86FF"
            fontSize="11"
            fontWeight="800"
            fontFamily="var(--font-lexend), sans-serif"
          >
            der
          </text>
        </g>

        {/* Card 2: Brand Purple card */}
        <g
          className="anim-card-2 cursor-pointer"
          onClick={onTapAudio}
        >
          <rect
            x="372"
            y="38"
            width="68"
            height="86"
            rx="11"
            fill="#7A63C9"
            stroke="#1E1B24"
            strokeWidth="2.6"
          />
          <text
            x="406"
            y="62"
            textAnchor="middle"
            fill="#FFFFFF"
            fontSize="12"
            fontWeight="800"
            fontFamily="var(--font-lexend), sans-serif"
          >
            Hallo!
          </text>
          {/* Live audio equalizer bars on purple card */}
          <rect
            x="389"
            y="78"
            width="4.5"
            height="18"
            rx="2.2"
            fill="#FFFFFF"
            className="animate-eq-bar"
            style={{ animationDelay: "0s" }}
          />
          <rect
            x="398"
            y="70"
            width="4.5"
            height="26"
            rx="2.2"
            fill="#F7B93E"
            className="animate-eq-bar"
            style={{ animationDelay: "0.25s" }}
          />
          <rect
            x="407"
            y="75"
            width="4.5"
            height="21"
            rx="2.2"
            fill="#FFFFFF"
            className="animate-eq-bar"
            style={{ animationDelay: "0.5s" }}
          />
          <rect
            x="416"
            y="81"
            width="4.5"
            height="15"
            rx="2.2"
            fill="#FFFFFF"
            className="animate-eq-bar"
            style={{ animationDelay: "0.18s" }}
          />
          <line
            x1="386"
            y1="108"
            x2="426"
            y2="108"
            stroke="#FFFFFF"
            strokeOpacity="0.55"
            strokeWidth="2.5"
            strokeLinecap="round"
          />
        </g>

        {/* Card 3: Warm Yellow card */}
        <g
          className="anim-card-3 cursor-pointer"
          onClick={onTapAudio}
        >
          <rect
            x="452"
            y="74"
            width="64"
            height="80"
            rx="11"
            fill="#F7B93E"
            stroke="#1E1B24"
            strokeWidth="2.6"
          />
          <text
            x="484"
            y="98"
            textAnchor="middle"
            fill="#1E1B24"
            fontSize="11"
            fontWeight="800"
            fontFamily="var(--font-lexend), sans-serif"
          >
            die / das
          </text>
          <path
            d="M466 116 Q475 110 484 116 T502 116"
            stroke="#1E1B24"
            strokeWidth="2.4"
            strokeLinecap="round"
            fill="none"
          />
          <path
            d="M470 128 Q478 123 486 128 T500 128"
            stroke="#1E1B24"
            strokeOpacity="0.65"
            strokeWidth="2.2"
            strokeLinecap="round"
            fill="none"
          />
        </g>

        {/* ═══════════════ CHAIR BACK ═══════════════ */}
        <path
          d="M96 220 C96 205 112 200 126 204 L144 338 L108 338 Z"
          fill="#C99663"
          stroke="#1E1B24"
          strokeWidth="2.8"
          strokeLinejoin="round"
        />
        <rect
          x="104"
          y="334"
          width="96"
          height="16"
          rx="6"
          fill="#B6804D"
          stroke="#1E1B24"
          strokeWidth="2.8"
        />
        <line
          x1="120"
          y1="350"
          x2="112"
          y2="424"
          stroke="#1E1B24"
          strokeWidth="6"
          strokeLinecap="round"
        />
        <line
          x1="120"
          y1="350"
          x2="112"
          y2="424"
          stroke="#C99663"
          strokeWidth="2.5"
          strokeLinecap="round"
        />
        <line
          x1="184"
          y1="350"
          x2="190"
          y2="424"
          stroke="#1E1B24"
          strokeWidth="6"
          strokeLinecap="round"
        />

        {/* ═══════════════ STUDENT PERSON (ANIMATED!) ═══════════════ */}
        {/* Torso / Green Sweater */}
        <path
          d="M140 212 C140 188 166 178 194 180 C226 182 246 204 252 248 L244 336 L142 336 Z"
          fill="#2D6E52"
          stroke="#1E1B24"
          strokeWidth="2.8"
          strokeLinejoin="round"
        />
        {/* Sweater collar */}
        <path
          d="M174 182 Q196 196 214 182"
          stroke="#1E1B24"
          strokeWidth="2.6"
          fill="#F5C9A6"
        />
        {/* Neck */}
        <rect
          x="184"
          y="162"
          width="22"
          height="24"
          rx="8"
          fill="#F5C9A6"
          stroke="#1E1B24"
          strokeWidth="2.6"
        />

        {/* Animated Head + Headphones + Blinking Eyes */}
        <g className="anim-head-bob">
          {/* Headphone top band */}
          <path
            d="M156 124 C156 80 230 78 232 122"
            stroke="#7A63C9"
            strokeWidth="10"
            strokeLinecap="round"
            fill="none"
          />
          <path
            d="M156 124 C156 80 230 78 232 122"
            stroke="#1E1B24"
            strokeWidth="2.6"
            strokeLinecap="round"
            fill="none"
          />

          {/* Face */}
          <path
            d="M168 118 C168 94 224 94 228 124 C232 152 216 172 194 172 C174 172 166 154 168 118 Z"
            fill="#F5C9A6"
            stroke="#1E1B24"
            strokeWidth="2.6"
          />

          {/* Hair */}
          <path
            d="M160 128 C156 96 184 82 214 88 C232 92 238 106 234 118 C222 108 206 106 190 112 C178 116 170 128 168 142 C162 138 160 134 160 128 Z"
            fill="#5C3A28"
            stroke="#1E1B24"
            strokeWidth="2.6"
            strokeLinejoin="round"
          />

          {/* Soft blush */}
          <ellipse
            cx="215"
            cy="144"
            rx="6"
            ry="3.5"
            fill="#EA4E3D"
            opacity="0.24"
          />

          {/* Blinking Eyes */}
          <g className="anim-blink">
            <circle cx="204" cy="132" r="3" fill="#1E1B24" />
            <circle cx="220" cy="131" r="3" fill="#1E1B24" />
          </g>
          {/* Eyebrows */}
          <path
            d="M198 123 Q204 120 209 123"
            stroke="#1E1B24"
            strokeWidth="2"
            strokeLinecap="round"
          />
          <path
            d="M216 122 Q221 119 225 122"
            stroke="#1E1B24"
            strokeWidth="2"
            strokeLinecap="round"
          />
          {/* Nose */}
          <path
            d="M216 136 L219 142 L214 143"
            stroke="#1E1B24"
            strokeWidth="2"
            strokeLinecap="round"
            strokeLinejoin="round"
          />
          {/* Calm smile */}
          <path
            d="M204 152 Q212 157 219 151"
            stroke="#1E1B24"
            strokeWidth="2.2"
            strokeLinecap="round"
            fill="none"
          />

          {/* Purple Headphone Earcup */}
          <rect
            x="152"
            y="122"
            width="22"
            height="34"
            rx="11"
            fill="#7A63C9"
            stroke="#1E1B24"
            strokeWidth="2.6"
          />
          <rect
            x="160"
            y="128"
            width="8"
            height="22"
            rx="4"
            fill="#A592E2"
          />

          {/* Pulsing sound arcs coming from headphones */}
          <path
            d="M144 130 C138 135 138 143 144 148"
            stroke="#7A63C9"
            strokeWidth="2.4"
            strokeLinecap="round"
            className="anim-wave-ring"
          />
          <path
            d="M135 124 C127 133 127 145 135 154"
            stroke="#7A63C9"
            strokeWidth="2.2"
            strokeLinecap="round"
            className="anim-wave-ring"
            style={{ animationDelay: "0.45s" }}
          />
        </g>

        {/* ═══════════════ DESK ═══════════════ */}
        <rect
          x="212"
          y="302"
          width="368"
          height="20"
          rx="6"
          fill="#D4A373"
          stroke="#1E1B24"
          strokeWidth="2.8"
        />
        {/* Desk legs */}
        <rect
          x="238"
          y="322"
          width="16"
          height="104"
          rx="4"
          fill="#C28E5C"
          stroke="#1E1B24"
          strokeWidth="2.6"
        />
        <rect
          x="536"
          y="322"
          width="16"
          height="104"
          rx="4"
          fill="#C28E5C"
          stroke="#1E1B24"
          strokeWidth="2.6"
        />

        {/* ═══════════════ STEAMING COFFEE MUG ═══════════════ */}
        {/* Animated rising steam */}
        <path
          d="M258 242 C252 232 264 224 258 214"
          stroke="#A7A29A"
          strokeWidth="2.4"
          strokeLinecap="round"
          className="anim-steam-1"
        />
        <path
          d="M270 242 C264 231 276 223 270 212"
          stroke="#A7A29A"
          strokeWidth="2.4"
          strokeLinecap="round"
          className="anim-steam-2"
        />
        <path
          d="M281 244 C276 234 286 226 281 216"
          stroke="#A7A29A"
          strokeWidth="2.2"
          strokeLinecap="round"
          className="anim-steam-3"
        />
        {/* Mug handle */}
        <path
          d="M286 266 C298 266 298 288 286 288"
          stroke="#1E1B24"
          strokeWidth="3"
          fill="none"
        />
        {/* Mug body */}
        <rect
          x="248"
          y="256"
          width="38"
          height="46"
          rx="7"
          fill="#F7B93E"
          stroke="#1E1B24"
          strokeWidth="2.6"
        />

        {/* ═══════════════ LAPTOP ═══════════════ */}
        {/* Laptop screen */}
        <path
          d="M418 192 L506 202 L488 292 L396 284 Z"
          fill="#FFFFFF"
          stroke="#1E1B24"
          strokeWidth="2.8"
          strokeLinejoin="round"
        />
        {/* Inner screen panel */}
        <path
          d="M424 202 L496 210 L481 282 L408 275 Z"
          fill="#F5F1E9"
          stroke="#1E1B24"
          strokeWidth="1.8"
          strokeLinejoin="round"
        />
        {/* Screen UI elements */}
        <rect
          x="426"
          y="214"
          width="48"
          height="10"
          rx="5"
          fill="#7A63C9"
          opacity="0.85"
          transform="rotate(6 426 214)"
        />
        <rect
          x="422"
          y="234"
          width="54"
          height="7"
          rx="3.5"
          fill="#2D6E52"
          opacity="0.55"
          transform="rotate(6 422 234)"
        />
        <rect
          x="419"
          y="249"
          width="38"
          height="7"
          rx="3.5"
          fill="#EA4E3D"
          opacity="0.55"
          transform="rotate(6 419 249)"
        />
        {/* Laptop base / keyboard */}
        <path
          d="M326 288 L488 290 L496 302 L318 302 Z"
          fill="#E5E0D5"
          stroke="#1E1B24"
          strokeWidth="2.6"
          strokeLinejoin="round"
        />

        {/* ═══════════════ ANIMATED TYPING ARMS & HANDS ═══════════════ */}
        {/* Back arm (Right hand typing) */}
        <g className="anim-type-r">
          <path
            d="M236 244 L344 276 L372 284 C382 286 382 296 370 296 L332 292 L226 266 Z"
            fill="#245A43"
            stroke="#1E1B24"
            strokeWidth="2.6"
            strokeLinejoin="round"
          />
          <ellipse
            cx="372"
            cy="288"
            rx="14"
            ry="7.5"
            fill="#F5C9A6"
            stroke="#1E1B24"
            strokeWidth="2.4"
          />
        </g>

        {/* Front arm (Left hand typing) */}
        <g className="anim-type-l">
          <path
            d="M174 238 C178 274 202 292 238 292 L340 292 C350 292 352 276 338 274 L244 268 L206 234 Z"
            fill="#2D6E52"
            stroke="#1E1B24"
            strokeWidth="2.8"
            strokeLinejoin="round"
          />
          <ellipse
            cx="344"
            cy="285"
            rx="15"
            ry="8"
            fill="#F5C9A6"
            stroke="#1E1B24"
            strokeWidth="2.5"
          />
        </g>

        {/* ═══════════════ SWAYING POTTED PLANT ═══════════════ */}
        <g className="anim-plant-sway">
          <path
            d="M538 258 C522 234 504 236 510 218 C524 222 536 236 540 256 Z"
            fill="#2D6E52"
            stroke="#1E1B24"
            strokeWidth="2.4"
            strokeLinejoin="round"
          />
          <path
            d="M542 256 C534 224 548 202 558 208 C562 224 554 242 545 256 Z"
            fill="#3B8766"
            stroke="#1E1B24"
            strokeWidth="2.4"
            strokeLinejoin="round"
          />
          <path
            d="M546 258 C558 232 580 230 578 248 C568 256 556 260 546 258 Z"
            fill="#2D6E52"
            stroke="#1E1B24"
            strokeWidth="2.4"
            strokeLinejoin="round"
          />
        </g>
        {/* Terracotta pot */}
        <path
          d="M520 258 L568 258 L560 302 L528 302 Z"
          fill="#E07A5F"
          stroke="#1E1B24"
          strokeWidth="2.6"
          strokeLinejoin="round"
        />
        <rect
          x="516"
          y="252"
          width="56"
          height="10"
          rx="4"
          fill="#EA8C72"
          stroke="#1E1B24"
          strokeWidth="2.4"
        />
      </svg>
    </div>
  );
}
