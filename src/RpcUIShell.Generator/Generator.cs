using System.Xml;
using System.Xml.Serialization;
using Microsoft.CodeAnalysis;
using RpcUIShell.Core;

namespace RpcUIShell.Generator;

#pragma warning disable RS1041 // This internal generator runs in the .NET 11 SDK compiler.
[Generator(LanguageNames.CSharp)]
#pragma warning restore RS1041
public class Generator : IIncrementalGenerator
{
    private static readonly object s_generationLock = new();

    public void Initialize(IncrementalGeneratorInitializationContext context)
    {
        context.RegisterPostInitializationOutput(AttributeGenerator.Generate);

        var additionalTextsProvider = context.AdditionalTextsProvider.Where((text) =>
        {
            return text.Path.EndsWith("Api.xml", StringComparison.Ordinal);
        }).Collect();

        var methodAttributesProvider = context.SyntaxProvider.ForAttributeWithMetadataName(
            AttributeGenerator.SurpressMethodByNameAttributeFullName,
            (syntaxNode, cancellationToken) => true,
            (generatorAttributeSyntaxContext, cancellationToken) => generatorAttributeSyntaxContext).Collect();

        var prropertyAttributesProvider = context.SyntaxProvider.ForAttributeWithMetadataName(
            AttributeGenerator.SurpressPropertyByNameAttributeFullName,
            (syntaxNode, cancellationToken) => true,
            (generatorAttributeSyntaxContext, cancellationToken) => generatorAttributeSyntaxContext).Collect();

        var attributesProvider = methodAttributesProvider.Combine(prropertyAttributesProvider);

        var provider = additionalTextsProvider.Combine(context.AnalyzerConfigOptionsProvider).Combine(attributesProvider);

        context.RegisterSourceOutput(provider, (sourceProductionContext, providers) =>
        {
            var apiText = providers.Left.Left.FirstOrDefault()?.GetText();
            if (apiText is null)
                return;

            // Client and server compilations can share the same generator assembly.
            lock (s_generationLock)
            {
                try
                {
                    LoadApi(apiText.ToString());

                    var configOptionsProvider = providers.Left.Right;
                    if (configOptionsProvider.GlobalOptions.TryGetValue("build_property.RpcUIShellGenerator_TypeMappingRootNamespace", out var rootNamespace))
                    {
                        TypeMappingGenerator.Generate(sourceProductionContext, rootNamespace);
                    }

                    if (configOptionsProvider.GlobalOptions.TryGetValue("build_property.RpcUIShellGenerator_GenerateApi", out var generateApi))
                    {
                        var surpressMethodByNameAttributes = providers.Right.Left;
                        var surpressPropertyByNameAttributes = providers.Right.Right;
                        AttributeGenerator.InitSurpressDictionary(
                            surpressMethodByNameAttributes,
                            surpressPropertyByNameAttributes);

                        ApiGenerator.Generate(sourceProductionContext);
                    }
                }
                finally
                {
                    AttributeGenerator.TermSurpressDictionary();
                    UnloadApi();
                }
            }
        });
    }

    public static Api? Api { get; private set; }

    private static void LoadApi(string content)
    {
        using var input = new StringReader(content);
        using var reader = XmlReader.Create(input, new XmlReaderSettings
        {
            DtdProcessing = DtdProcessing.Prohibit,
            XmlResolver = null
        });
        var serializer = new XmlSerializer(typeof(Api));
        Api = serializer.Deserialize(reader) as Api
            ?? throw new InvalidDataException("Invalid API description.");
    }

    private static void UnloadApi()
    {
        Api = null;
    }

    internal static string GetTargetNamespace(string serverNamespace)
    {
        if ((serverNamespace == Api!.ServerName) || (serverNamespace == "RpcUIShell.Core"))
        {
            return Api!.ModuleName;
        }
        else
        {
            return $"{Api!.ModuleName}.{serverNamespace}";
        }
    }

    internal static string GetTargetTypeFullName(string serverTypeFullName)
    {
        string serverTypeFullNameWithoutAssembly = serverTypeFullName.Split(',')[0];
        string targetTypeFullNameWithoutAssembly;

        if (serverTypeFullNameWithoutAssembly.StartsWith(Api!.ServerName, StringComparison.Ordinal))
        {
            targetTypeFullNameWithoutAssembly = $"{Api!.ModuleName}{serverTypeFullNameWithoutAssembly.Substring(Api!.ServerName.Length)}";
        }
        else if (serverTypeFullNameWithoutAssembly.StartsWith("RpcUIShell.Core", StringComparison.Ordinal))
        {
            targetTypeFullNameWithoutAssembly = $"{Api!.ModuleName}{serverTypeFullNameWithoutAssembly.Substring("RpcUIShell.Core".Length)}";
        }
        else
        {
            targetTypeFullNameWithoutAssembly = $"{Api!.ModuleName}.{serverTypeFullNameWithoutAssembly}";
        }
        return $"{targetTypeFullNameWithoutAssembly}, {Api!.ModuleName}";
    }
}
