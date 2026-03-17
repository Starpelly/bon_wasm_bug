using System;
using System.Collections;

using Bon;
using RaylibBeef;

namespace bon_wasm_bug;

class Program
{
	private const let ColBeefMain = Color(165, 47, 78, 255);
	private const let ColBeefOutline = Color(243, 157, 157, 255);

#if BF_PLATFORM_WASM
	private function void em_callback_func();

	[CLink, CallingConvention(.Stdcall)]
	private static extern void emscripten_set_main_loop(em_callback_func func, int32 fps, int32 simulateInfinteLoop);

	[CLink, CallingConvention(.Stdcall)]
	private static extern int32 emscripten_set_main_loop_timing(int32 mode, int32 value);

	[CLink, CallingConvention(.Stdcall)]
	private static extern double emscripten_get_now();

	private static void EmscriptenMainLoop()
	{
		Update();
	}
#endif

	[BonTarget]
	class ExampleSerialize
	{
		public String Text = new .() ~ delete _;

		[BonKeepUnlessSet]
		public List<BaseThing> Things = new .() ~ DeleteContainerAndItems!(_);
	}

	[BonTarget]
	abstract class BaseThing
	{
		public int Number1;
	}

	[BonTarget, BonPolyName("NewThing")]
	class NewThing : BaseThing
	{
		public int Number2;

		public this()
		{

		}

		public this(int num)
		{
			this.Number1 = num;
		}
	}

	public static int Main(String[] args)
	{
		Raylib.InitWindow(1280, 720, "bon test");
		Raylib.InitAudioDevice();

		let example = scope ExampleSerialize();
		example.Text.Set("example text");
		example.Things.Add(new NewThing(69));

		// In this context, val.dataPtr is a pointer to the field Text memory in ExampleSerialize, so we store the object reference (which is a void* generally) in there
		// I concede that this does not look intuitive, but its very generally usable. Also see Deserialize.MakeInstanceRef for where its called from.
		/*
		// This isn't necessary, apparently.
		gBonEnv.allocHandlers.Add(typeof(ExampleSerialize), new (val) => {
			*((void**)val.dataPtr) = Internal.UnsafeCastToPtr(new ExampleSerialize());
		});
		*/
		gBonEnv.allocHandlers.Add(typeof(String), new (val) => {
			*((void**)val.dataPtr) = Internal.UnsafeCastToPtr(new String());
		});

		gBonEnv.RegisterPolyType!(typeof(NewThing));

		let serialized = Bon.Serialize(example, .. scope .());

		ExampleSerialize deserialized = null;

		// Here's something interesting:
		// If you put this here:
		//
		// Console.WriteLine(scope $"Serialized: {serialized}");
		//
		// The browser tab will wait forever trying to do something.
		// My working theory is that Strings in Beef WASM are just completely inherently screwed in some way.

		// This line fails on wasm, but works perfectly fine on Windows.
		// THIS time, we appear to get a normal assert error? Something about bracketDepth == 0 at line 678, which is weird because the serialization should be one line.
		// Unless I'm misunderstanding the error.
		Bon.Deserialize<ExampleSerialize>(ref deserialized, serialized);

		Console.WriteLine(scope $"Serialized: {serialized}");
		Console.WriteLine(scope $"Deserialized: {deserialized}, ({deserialized.Things[0]})");

#if BF_PLATFORM_WASM
		emscripten_set_main_loop(=> EmscriptenMainLoop, 0, 1);
#else
		while (!Raylib.WindowShouldClose())
		{
			Update();
		}
#endif

		Raylib.CloseAudioDevice();
		Raylib.CloseWindow();

		Raylib.CloseWindow();

		return 0;
	}

	static void Update()
	{
		Raylib.BeginDrawing();

		Raylib.ClearBackground(Raylib.RAYWHITE);

		void DrawPlatform(char8* text)
			=> Raylib.DrawText(text, Raylib.GetScreenWidth() / 2 - (Raylib.MeasureText(text, 50) / 2), 40, 50, ColBeefOutline);

#if BF_PLATFORM_WASM
		DrawPlatform("webassembly");
#else
		DrawPlatform("windows");
#endif

		Raylib.DrawRectangle(Raylib.GetScreenWidth() / 2 - 128, Raylib.GetScreenHeight() / 2 - 128, 256, 256, ColBeefOutline);
		Raylib.DrawRectangle(Raylib.GetScreenWidth() / 2 - 112, Raylib.GetScreenHeight() / 2 - 112, 224, 224, ColBeefMain);

		Raylib.DrawText("raylib", Raylib.GetScreenWidth() / 2 - 44, Raylib.GetScreenHeight() / 2, 50, ColBeefOutline);
		Raylib.DrawText("beef", Raylib.GetScreenWidth() / 2 - 62, Raylib.GetScreenHeight() / 2 + 46, 50, ColBeefOutline);

		Raylib.DrawRectangle(Raylib.GetScreenWidth() / 2 + 54, Raylib.GetScreenHeight() / 2 + 54, 42, 42, ColBeefOutline);
		Raylib.DrawRectangle(Raylib.GetScreenWidth() / 2 + 62, Raylib.GetScreenHeight() / 2 + 62, 26, 26, Raylib.RAYWHITE);

		Raylib.DrawCircle(Raylib.GetMouseX(), Raylib.GetMouseY(), 20, ColBeefOutline);
		Raylib.DrawCircle(Raylib.GetMouseX(), Raylib.GetMouseY(), 8, ColBeefMain);

		Raylib.DrawFPS(20, 20);

		Raylib.EndDrawing();
	}
}